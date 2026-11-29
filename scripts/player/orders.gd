class_name Orders
## Knight Orders (sub-classes). Each order is a 75-point path:
##   - every 5th point: a signature PASSIVE
##   - points 25, 50, 75: an ULTIMATE (R). Each new one replaces the previous.
##   - other points: small themed bonuses cycling through MINORS
## Knight points = character level. Put points in any order, but only ONE order
## (your Main Order) can go past SECONDARY_CAP — so ultimates only come from it.
## No respec.

const PATH_LEN := 75
const SECONDARY_CAP := 20

const ORDERS := {
	"bastion": {
		"class": "knight",
		"name": "Bastion Knight", "color": Color(0.55, 0.72, 1.0),
		"desc": "The protector. Heavily armored, holds the line and grows stronger the more damage it absorbs.",
		"minors": [["hp_pct", 0.02, "+2% max health"], ["def", 1.0, "+1 defense"], ["block", 0.02, "Block stops 2% more damage"],
			["stam_regen", 0.04, "+4% stamina regeneration"], ["thorns", 0.015, "Reflect 1.5% of melee damage"]],
		"milestones": {
			5: {"id": "resolve", "name": "Resolve", "desc": "Damage you take or block builds Resolve (up to 100). Each point: +0.3% damage, +0.08 defense. Fades out of combat."},
			10: {"id": "shield_mastery", "name": "Shield Mastery", "desc": "Block lasts 1s longer and reflects 20% of blocked melee damage."},
			15: {"id": "hold_the_line", "name": "Hold the Line", "desc": "Standing still for 0.5s: immune to stuns and roots, Block covers every direction, Resolve builds twice as fast."},
			20: {"id": "iron_skin", "name": "Iron Skin", "desc": "Heavy armor no longer slows you, and +10% defense."},
			25: {"id": "rampart", "name": "Rampart", "ult": true, "cd": 40.0, "cost": 30, "desc": "ULTIMATE: raise a 5-tile stone wall in front of you for 8s."},
			30: {"id": "unbreakable", "name": "Unbreakable", "desc": "Stuns and roots last half as long. Above 50% health, no single hit can take you below 1 HP (every 30s)."},
			35: {"id": "rally", "name": "Rally", "desc": "Each time Resolve reaches 100, heal 15% of your max health."},
			40: {"id": "shield_slam", "name": "Shield Slam", "desc": "With a shield, basic attacks have a 20% chance to stun for 0.6s."},
			45: {"id": "juggernaut", "name": "Juggernaut", "desc": "Your hits deal extra damage equal to 3% of your max health."},
			50: {"id": "retribution", "name": "Retribution", "ult": true, "cd": 35.0, "cost": 20, "desc": "ULTIMATE: release all Resolve in a shockwave (more Resolve = more damage), stun for 1.5s and become invulnerable for 2s."},
			55: {"id": "last_bastion", "name": "Last Bastion", "desc": "Below 30% health: +50% defense."},
			60: {"id": "retaliation", "name": "Retaliation", "desc": "After you block a hit, your next attack deals +60%."},
			65: {"id": "living_fortress", "name": "Living Fortress", "desc": "Dropping below 30% health: become a fortress for 6s — 80% less damage, rooted, enemies around you slowed. (90s cooldown)"},
			70: {"id": "aegis", "name": "Aegis", "desc": "Every 20s you gain a barrier that absorbs 15% of your max health."},
			75: {"id": "citadel", "name": "Citadel", "ult": true, "cd": 60.0, "cost": 40, "desc": "ULTIMATE: for 8s take 70% less damage, reflect 50% of every hit, and pull nearby enemies to you, slowed. Resolve maxes out."},
		},
	},
	"blood": {
		"class": "knight",
		"name": "Blood Knight", "color": Color(1.0, 0.3, 0.35),
		"desc": "The risk-taker. Spends its own life to fight harder and claws it back with lifesteal.",
		"minors": [["lifesteal", 0.006, "+0.6% lifesteal"], ["low_hp_dmg", 0.03, "+3% damage while under 50% health"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["skill_dmg", 0.02, "+2% skill damage"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "blood_price", "name": "Blood Price", "desc": "Skill on cooldown? Pay health to use it anyway (+20% damage). Costs 10% max health, +5% for each use in a row, and can't take you below 40%."},
			10: {"id": "thirst", "name": "Thirst", "desc": "+5% lifesteal, plus up to +10% more the lower your health is."},
			15: {"id": "bleeding_edge", "name": "Bleeding Edge", "desc": "Basic attacks make enemies bleed."},
			20: {"id": "adrenal_surge", "name": "Adrenal Surge", "desc": "Below 50% health: +15% attack speed."},
			25: {"id": "bloodletting", "name": "Bloodletting", "ult": true, "cd": 30.0, "cost": 0, "desc": "ULTIMATE: spend 20% of your current health. For 8s: +50% damage, every hit bleeds, double lifesteal."},
			30: {"id": "feast", "name": "Feast", "desc": "Kills heal you for 6% of your max health."},
			35: {"id": "hemorrhage", "name": "Hemorrhage", "desc": "Bleeding enemies take +20% damage from you."},
			40: {"id": "crimson_frenzy", "name": "Crimson Frenzy", "desc": "Dropping below 20% health: for 4s you can't fall below 1 HP and attack 40% faster. (90s cooldown)"},
			45: {"id": "sanguine_armor", "name": "Sanguine Armor", "desc": "Lifesteal beyond full health becomes a blood barrier (up to 20% of max health)."},
			50: {"id": "exsanguinate", "name": "Exsanguinate", "ult": true, "cd": 35.0, "cost": 0, "desc": "ULTIMATE: tear the blood from every enemy nearby: damage equal to 25% of their missing health (+ your attack), and heal for all of it."},
			55: {"id": "blood_moon", "name": "Blood Moon", "desc": "Kills leave blood pools for 10s: walk over one to heal 8%; enemies standing in it bleed."},
			60: {"id": "deaths_door", "name": "Death's Door", "desc": "The lower your health, the more damage you deal (up to +60%)."},
			65: {"id": "transfusion", "name": "Transfusion", "desc": "Kills refund half of the health you paid for skills in the last 10s."},
			70: {"id": "vampiric_aura", "name": "Vampiric Aura", "desc": "Enemies near you lose 1% of their max health per second, and you heal that much."},
			75: {"id": "crimson_avatar", "name": "Crimson Avatar", "ult": true, "cd": 75.0, "cost": 0, "desc": "ULTIMATE: for 10s deal +60% damage, your attacks hit everything in front of you and lifesteal 30% — and for the first 5s you can't die. When it ends you lose 30% of your current health."},
		},
	},
	"constellation": {
		"class": "knight",
		"name": "Constellation Knight", "color": Color(0.7, 0.75, 1.0),
		"desc": "The mystic. Armor like a night sky; star-form companions fight beside it.",
		"minors": [["summon_dmg", 0.04, "+4% companion damage"], ["summon_hp", 0.04, "+4% companion health"], ["skill_dmg", 0.015, "+1.5% skill damage"],
			["stamina", 4.0, "+4 max stamina"], ["cdr", 0.015, "1.5% shorter cooldowns"]],
		"milestones": {
			5: {"id": "comp_hunter", "name": "Star Hunter", "desc": "A star-archer companion follows you and shoots your enemies. Returns 30s after falling."},
			10: {"id": "star_bolt", "name": "Star Bolt", "desc": "Every 4th basic attack also fires a star bolt."},
			15: {"id": "comp_bear", "name": "Star Bear", "desc": "A star-bear companion joins you and draws nearby enemies onto itself. Returns 45s after falling."},
			20: {"id": "celestial_guidance", "name": "Celestial Guidance", "desc": "Companions deal +30% damage and heal slowly while near you."},
			25: {"id": "call_the_hunt", "name": "Call the Hunt", "ult": true, "cd": 35.0, "cost": 30, "desc": "ULTIMATE: your companions are empowered for 10s (double damage, faster) and the hunter looses a volley."},
			30: {"id": "comp_serpent", "name": "Star Serpent", "desc": "A star-serpent companion joins you; its bites poison and root. Returns 40s after falling."},
			35: {"id": "constellation_link", "name": "Constellation Link", "desc": "With all 3 companions alive: +15% damage and defense."},
			40: {"id": "starlight_step", "name": "Starlight Step", "desc": "Movement skills leave a trail of starlight that damages enemies."},
			45: {"id": "twinkle", "name": "Twinkle", "desc": "Fallen companions explode in starlight and return twice as fast."},
			50: {"id": "starbound_blade", "name": "Starbound Blade", "ult": true, "cd": 30.0, "cost": 25, "desc": "ULTIMATE: for 12s every hit fires a star bolt and poisons, you gain +20% defense, and companions strike with you."},
			55: {"id": "night_sky", "name": "Night Sky", "desc": "At night: companions deal +50% damage and you deal +15%."},
			60: {"id": "gravity_well", "name": "Gravity Well", "desc": "Star bolts slow; the serpent roots far more often."},
			65: {"id": "starfall", "name": "Starfall", "desc": "Every 20s a star crashes onto a nearby enemy."},
			70: {"id": "zodiac", "name": "Zodiac", "desc": "Companions have double health and share 30% of your armor."},
			75: {"id": "supernova", "name": "Supernova", "ult": true, "cd": 70.0, "cost": 50, "desc": "ULTIMATE: after a short charge, a star explodes around you: huge damage, stuns everything nearby, fully heals your companions."},
		},
	},
	# ================================================================ ARCHER ORDERS
	"sylph": {
		"class": "archer",
		"name": "Sylph Archer", "color": Color(0.55, 0.95, 0.75),
		"desc": "Child of the wind gods and the fae. Wind arrows push and pull, fairies fight beside you.",
		"minors": [["move_spd", 0.01, "+1% move speed"], ["skill_dmg", 0.02, "+2% skill damage"], ["stamina", 4.0, "+4 max stamina"],
			["cdr", 0.015, "1.5% shorter cooldowns"], ["dodge", 0.005, "+0.5% dodge"]],
		"milestones": {
			5: {"id": "tailwind", "name": "Tailwind", "desc": "Moving builds wind (up to 5): each +3% move speed and +4% arrow speed and range. Fades when you stand still."},
			10: {"id": "fairy_familiar", "name": "Fairy Familiar", "desc": "A fairy follows you, shoots sparkles at your enemies and heals you when you're out of combat."},
			15: {"id": "gust_shot", "name": "Gust Shot", "desc": "Every 4th basic arrow knocks the target back."},
			20: {"id": "featherfall", "name": "Featherfall", "desc": "After a movement skill: 1.5s immune to slows, roots and traps."},
			25: {"id": "cyclone", "name": "Cyclone", "ult": true, "cd": 30.0, "cost": 25, "desc": "ULTIMATE: a tornado that pulls enemies in, spins them for 4s, then flings them away."},
			30: {"id": "will_o_wisp", "name": "Will-o'-Wisp", "desc": "Fairy sparkles blind enemies for 2s (blinded monsters lose track of you)."},
			35: {"id": "updraft", "name": "Updraft", "desc": "+15% damage while your Tailwind is full."},
			40: {"id": "second_fairy", "name": "Second Fairy", "desc": "A second fairy joins you."},
			45: {"id": "eye_of_storm", "name": "Eye of the Storm", "desc": "25% of enemy projectiles are blown aside before they hit you."},
			50: {"id": "fairy_court", "name": "Fairy Court", "ult": true, "cd": 40.0, "cost": 30, "desc": "ULTIMATE: a fairy ring for 10s. Inside it you heal 3% per second and fairies shoot every enemy near it."},
			55: {"id": "fae_shield", "name": "Fae Shield", "desc": "Dropping below 30% health: your fairies shield you for 25% of your max health (60s cooldown)."},
			60: {"id": "gale_force", "name": "Gale Force", "desc": "Enemies you knock back into walls or trees are stunned for 2s."},
			65: {"id": "skys_favor", "name": "Sky's Favor", "desc": "Critical hits call down a gust that hits and pushes everything around the target."},
			70: {"id": "zephyr", "name": "Zephyr", "desc": "+10% move speed and +5% dodge."},
			75: {"id": "wrath_sky_god", "name": "Wrath of the Sky God", "ult": true, "cd": 70.0, "cost": 40, "desc": "ULTIMATE: rise into the air for 8s. Melee and traps can't touch you while a storm of wind arrows rains on every enemy near you."},
		},
	},
	"outrider": {
		"class": "archer",
		"name": "Outrider", "color": Color(0.95, 0.7, 0.4),
		"desc": "The horse archer. Ride across the map, shoot at full gallop, run enemies down.",
		"minors": [["horse_hp", 0.04, "+4% horse health"], ["move_spd", 0.01, "+1% move speed"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["max_hp_flat", 3.0, "+3 max health"], ["stamina", 4.0, "+4 max stamina"]],
		"milestones": {
			5: {"id": "call_horse", "name": "Call Horse", "desc": "Press F to mount your horse: +60% speed and you shoot at full speed while riding. It takes 25% of the damage aimed at you; if it falls you're thrown off (back in 40s)."},
			10: {"id": "parthian_shot", "name": "Parthian Shot", "desc": "Arrows shot while moving away from the target deal +25% damage."},
			15: {"id": "hooves", "name": "Hooves", "desc": "While riding, your horse kicks enemies behind you."},
			20: {"id": "barding", "name": "Barding", "desc": "Your horse takes 50% of the damage aimed at you and has 50% more health."},
			25: {"id": "trample", "name": "Trample", "ult": true, "cd": 25.0, "cost": 20, "desc": "ULTIMATE: gallop forward, running over and knocking aside everything in your path (stuns)."},
			30: {"id": "momentum", "name": "Momentum", "desc": "The longer you ride without stopping, the harder you hit (up to +30%)."},
			35: {"id": "horse_jump", "name": "Jump", "desc": "While riding: Space leaps over walls, chasms and traps (5s cooldown). Riding never triggers traps."},
			40: {"id": "rearing", "name": "Rearing", "desc": "Mounting up stuns enemies around you for 1s."},
			45: {"id": "warhorse", "name": "Warhorse", "desc": "Your horse has double health and slowly heals."},
			50: {"id": "nightmare_steed", "name": "Nightmare Steed", "ult": true, "cd": 45.0, "cost": 30, "desc": "ULTIMATE: for 10s your horse becomes an undead armored steed that can't be hurt. Every right click blinks you toward the mouse (every 0.5s)."},
			55: {"id": "drive_by", "name": "Drive-by", "desc": "Galloping past enemies slashes them."},
			60: {"id": "unbreakable_bond", "name": "Unbreakable Bond", "desc": "If your horse falls: 4s of invulnerability and +50% speed."},
			65: {"id": "trick_riding", "name": "Trick Riding", "desc": "+10% dodge while riding."},
			70: {"id": "endless_ride", "name": "Endless Ride", "desc": "Stamina regenerates twice as fast while riding."},
			75: {"id": "dragon_rider", "name": "Dragon Rider", "ult": true, "cd": 75.0, "cost": 40, "desc": "ULTIMATE: for 10s your horse becomes a DRAGON that keeps breathing fireballs at your enemies, and you become extremely fast."},
		},
	},
	"trickster": {
		"class": "archer",
		"name": "Trickster", "color": Color(0.7, 0.45, 0.95),
		"desc": "Traps, poison and deception. The raid saboteur.",
		"minors": [["poison_dmg", 0.03, "+3% poison damage"], ["trap_dmg", 0.04, "+4% trap damage"], ["dodge", 0.005, "+0.5% dodge"],
			["skill_dmg", 0.02, "+2% skill damage"], ["atk_speed", 0.01, "+1% attack speed"]],
		"milestones": {
			5: {"id": "venom_arrows", "name": "Venom Arrows", "desc": "Basic attacks stack poison on the target (up to 5): more stacks, more damage."},
			10: {"id": "hidden_traps", "name": "Hidden Traps", "desc": "Traps you build deal +40% damage (and in raids the enemy player won't see them)."},
			15: {"id": "quick_setup", "name": "Quick Setup", "desc": "Placing a trap has a 30% chance not to use it up, and one-shot traps have a 50% chance to rearm."},
			20: {"id": "toxic_mastery", "name": "Toxic Mastery", "desc": "+30% poison damage, and poisoned enemies are slowed."},
			25: {"id": "puppet_show", "name": "Puppet Show", "ult": true, "cd": 30.0, "cost": 25, "desc": "ULTIMATE: 3 decoys of you draw enemies in for 6s, then burst into poison clouds."},
			30: {"id": "trap_arrow", "name": "Trap Arrow", "desc": "Every 6s your next basic arrow roots its target and leaves a web trap where it hits."},
			35: {"id": "decoy_dodge", "name": "Decoy Dodge", "desc": "Movement skills leave a decoy behind that enemies attack for 3s."},
			40: {"id": "contagion", "name": "Contagion", "desc": "Poisoned enemies spread their poison when they die."},
			45: {"id": "rigged", "name": "Rigged", "desc": "Your traps explode when triggered, hurting everything nearby."},
			50: {"id": "mirage_snare", "name": "Mirage Snare", "ult": true, "cd": 45.0, "cost": 30, "desc": "ULTIMATE: release a lantern-imp snare that HUNTS the nearest enemy and bursts on touch: everything nearby is BLIND for 20s (bosses 8s)."},
			55: {"id": "paralysis", "name": "Paralysis", "desc": "At 5 poison stacks the target is paralyzed (stunned 1.5s)."},
			60: {"id": "fake_loot", "name": "Fake Loot", "desc": "You can craft Trick Chests: fake treasure that lures monsters and bursts into poison."},
			65: {"id": "trap_network", "name": "Trap Network", "desc": "When one of your traps goes off, your other traps within 4 tiles go off too."},
			70: {"id": "neurotoxin", "name": "Neurotoxin", "desc": "Poisoned enemies deal 20% less damage."},
			75: {"id": "phantom_titan", "name": "Phantom Titan", "ult": true, "cd": 80.0, "cost": 40, "desc": "ULTIMATE: conjure a huge imaginary titan for 15s. It hunts down your enemies and smashes them for massive damage."},
		},
	},
	# ================================================================ MAGE ORDERS
	"necromancer": {
		"class": "mage",
		"name": "Necromancer", "color": Color(0.55, 0.9, 0.55),
		"desc": "Death magic. The monsters you kill rise again and fight for you. Your ultimate is PASSIVE: it raises the dead on its own.",
		"minors": [["summon_dmg", 0.04, "+4% undead damage"], ["summon_hp", 0.04, "+4% undead health"], ["skill_dmg", 0.02, "+2% skill damage"],
			["lifesteal", 0.004, "+0.4% lifesteal"], ["stamina", 4.0, "+4 max stamina"]],
		"milestones": {
			5: {"id": "soul_harvest", "name": "Soul Harvest", "desc": "Kills give you a soul (up to 10): each +2% skill damage. Souls fade slowly out of combat."},
			10: {"id": "life_drain", "name": "Life Drain", "desc": "Your basic attacks heal you for 5% of the damage."},
			15: {"id": "bone_armor", "name": "Bone Armor", "desc": "Hit while under 50% health with 5+ souls: spend 5 souls for a bone barrier worth 20% of your max health (20s cooldown)."},
			20: {"id": "curse_weakness", "name": "Curse of Weakness", "desc": "Enemies you hit deal 15% less damage for 4s."},
			25: {"id": "raise_dead", "name": "Raise Dead", "ult": true, "passive": true, "cap": 3, "desc": "PASSIVE ULTIMATE: monsters you kill rise as your undead (any monster, even big ones). Up to 3 at a time; a new one replaces the oldest."},
			30: {"id": "corpse_explosion", "name": "Corpse Explosion", "desc": "When one of your undead falls, it explodes, hurting enemies around it."},
			35: {"id": "grave_chill", "name": "Grave Chill", "desc": "Your undead's attacks slow enemies."},
			40: {"id": "unholy_bond", "name": "Unholy Bond", "desc": "Your nearest undead takes 30% of the damage aimed at you."},
			45: {"id": "dark_pact", "name": "Dark Pact", "desc": "Your undead deal 30% more damage."},
			50: {"id": "lord_of_bones", "name": "Lord of Bones", "ult": true, "passive": true, "cap": 6, "desc": "PASSIVE ULTIMATE: up to 6 undead at a time."},
			55: {"id": "plague", "name": "Plague", "desc": "Cursed enemies that die spread the curse and a sickness to enemies around them."},
			60: {"id": "grave_pact", "name": "Grave Pact", "desc": "Once every 60s, a killing blow leaves you at 1 health instead."},
			65: {"id": "soul_siphon", "name": "Soul Siphon", "desc": "+2% damage for each of your undead (up to +20%)."},
			70: {"id": "undying_horde", "name": "Undying Horde", "desc": "Your undead have double health and slowly heal."},
			75: {"id": "army_of_the_dead", "name": "Army of the Dead", "ult": true, "passive": true, "cap": 20, "desc": "PASSIVE ULTIMATE: up to 20 undead at a time. An army."},
		},
	},
	"elemental": {
		"class": "mage",
		"name": "Elemental Mage", "color": Color(1.0, 0.6, 0.35),
		"desc": "Master of the elements. At 25 points choose FIRE, WATER or AIR (forever): all your ultimates come from that element.",
		"minors": [["skill_dmg", 0.025, "+2.5% skill damage"], ["stam_regen", 0.04, "+4% stamina regeneration"], ["stamina", 4.0, "+4 max stamina"],
			["cdr", 0.015, "1.5% shorter cooldowns"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "elemental_attunement", "name": "Elemental Attunement", "desc": "Skill hits have a 25% chance to burn, chill (slow) or shock (stun). Once you choose an element, always its effect: fire burns, water chills, air shocks."},
			10: {"id": "mana_font", "name": "Mana Font", "desc": "+30% stamina regeneration."},
			15: {"id": "elemental_shield", "name": "Elemental Shield", "desc": "Every 20s you gain a barrier worth 10% of your max health."},
			20: {"id": "overload", "name": "Overload", "desc": "Every 5th skill you cast deals +50% damage."},
			25: {"id": "element_1", "name": "Element: First Ultimate", "ult": true, "element_ult": 1, "desc": "Choose FIRE (Fireball), WATER (Tidal Wave) or AIR (Wind Blades). The choice is forever."},
			30: {"id": "elemental_mastery", "name": "Elemental Mastery", "desc": "+15% skill damage."},
			35: {"id": "elemental_weakness", "name": "Elemental Weakness", "desc": "Burned, chilled or shocked enemies take 15% more damage from you."},
			40: {"id": "arcane_flow", "name": "Arcane Flow", "desc": "Skills cost 20% less stamina."},
			45: {"id": "elemental_ward", "name": "Elemental Ward", "desc": "Above 70% stamina you take 15% less damage."},
			50: {"id": "element_2", "name": "Element: Second Ultimate", "ult": true, "element_ult": 2, "desc": "FIRE: Meteor. WATER: Maelstrom. AIR: Thunderstorm."},
			55: {"id": "cascade", "name": "Cascade", "desc": "Overload triggers every 3rd skill instead of every 5th."},
			60: {"id": "storm_heart", "name": "Storm Heart", "desc": "Basic attacks have a 15% chance to fire a free elemental bolt."},
			65: {"id": "resonance", "name": "Resonance", "desc": "Each different skill you use within 6s gives +8% damage (up to 3)."},
			70: {"id": "archmage", "name": "Archmage", "desc": "15% shorter cooldowns."},
			75: {"id": "element_3", "name": "Element: Third Ultimate", "ult": true, "element_ult": 3, "desc": "FIRE: Phoenix Form. WATER: Deluge. AIR: Eye of the Hurricane."},
		},
	},
	"chronomancer": {
		"class": "mage",
		"name": "Chronomancer", "color": Color(1.0, 0.85, 0.4),
		"desc": "Time magic. Slow your enemies, speed yourself up, undo mistakes, and stop time itself.",
		"minors": [["cdr", 0.015, "1.5% shorter cooldowns"], ["move_spd", 0.01, "+1% move speed"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["dodge", 0.005, "+0.5% dodge"], ["skill_dmg", 0.02, "+2% skill damage"]],
		"milestones": {
			5: {"id": "haste", "name": "Haste", "desc": "Every skill you cast gives +10% move speed for 3s."},
			10: {"id": "slow_touch", "name": "Slow Touch", "desc": "Your basic attacks slow enemies."},
			15: {"id": "temporal_echo", "name": "Temporal Echo", "desc": "20% chance a skill casts itself again 0.5s later, for free."},
			20: {"id": "borrowed_time", "name": "Borrowed Time", "desc": "Your cooldowns tick 15% faster."},
			25: {"id": "rewind", "name": "Rewind", "ult": true, "cd": 12.0, "cost": 15, "desc": "ULTIMATE: jump back to where you were 4s ago, with the health you had then (if it was more). Short cooldown."},
			30: {"id": "time_slip", "name": "Time Slip", "desc": "20% chance to undo a big hit (more than 15% of your max health)."},
			35: {"id": "accelerate", "name": "Accelerate", "desc": "Kills take 2s off all your skill cooldowns."},
			40: {"id": "decay", "name": "Decay", "desc": "Slowed, rooted or stunned enemies take 20% more damage from you."},
			45: {"id": "foresight", "name": "Foresight", "desc": "After 4s without being hit, you dodge the next attack."},
			50: {"id": "time_bubble", "name": "Time Bubble", "ult": true, "cd": 35.0, "cost": 30, "desc": "ULTIMATE: a big dome for 6s: enemies and their projectiles inside it are almost frozen, while you move normally."},
			55: {"id": "paradox", "name": "Paradox", "desc": "Rewind also resets your skill cooldowns."},
			60: {"id": "entropy", "name": "Entropy", "desc": "Your bleeding, burning and poison deal 50% more damage."},
			65: {"id": "stasis", "name": "Stasis", "desc": "Dropping below 20% health: you freeze in time for 2s (nothing can hurt you) and heal 15%. (90s cooldown)"},
			70: {"id": "quickening", "name": "Quickening", "desc": "+15% attack speed and 10% shorter cooldowns."},
			75: {"id": "time_stop", "name": "Time Stop", "ult": true, "cd": 70.0, "cost": 40, "desc": "ULTIMATE: for 4s EVERYTHING stops except you: monsters, players, arrows."},
		},
	},
}

# The Elemental Mage's ultimates, by element (chosen at 25 points, forever).
const ELEMENTS := ["fire", "water", "air"]
const ELEMENT_NAMES := {"fire": "Fire", "water": "Water", "air": "Air"}
const ELEMENT_COLORS := {"fire": Color(1.0, 0.5, 0.2), "water": Color(0.35, 0.65, 1.0), "air": Color(0.75, 1.0, 0.9)}
const ELEMENT_ULTS := {
	"fire": [
		{"id": "fireball", "name": "Fireball", "cd": 9.0, "cost": 20, "desc": "ULTIMATE: hurl a huge, fast fireball (easy to hit): it explodes, burning everything around."},
		{"id": "meteor", "name": "Meteor", "cd": 30.0, "cost": 30, "desc": "ULTIMATE: a meteor crashes where you aim after a moment: massive damage, stun and burning."},
		{"id": "phoenix_form", "name": "Phoenix Form", "cd": 75.0, "cost": 40, "desc": "ULTIMATE: for 10s you fly in flames: melee and traps can't touch you, everything near you burns, and if you'd die, you rise again with half your health."},
	],
	"water": [
		{"id": "tidal_wave", "name": "Tidal Wave", "cd": 14.0, "cost": 22, "desc": "ULTIMATE: a wave crashes forward, hitting, pushing and slowing everything in a wide line."},
		{"id": "maelstrom", "name": "Maelstrom", "cd": 35.0, "cost": 30, "desc": "ULTIMATE: a whirlpool for 6s drags enemies to its center, slowing and hurting them."},
		{"id": "deluge", "name": "Deluge", "cd": 70.0, "cost": 40, "desc": "ULTIMATE: a giant flood around you: huge damage, every enemy frozen solid for 3s, and you heal 30%."},
	],
	"air": [
		{"id": "wind_blades", "name": "Wind Blades", "cd": 12.0, "cost": 20, "desc": "ULTIMATE: a fan of 7 slicing gusts that pass through enemies."},
		{"id": "thunderstorm", "name": "Thunderstorm", "cd": 35.0, "cost": 30, "desc": "ULTIMATE: for 6s lightning strikes the enemies around you again and again, stunning them."},
		{"id": "hurricane", "name": "Eye of the Hurricane", "cd": 70.0, "cost": 40, "desc": "ULTIMATE: for 8s a storm whirls around you: you move very fast, enemies near you are hit and thrown back, and their arrows are blown away."},
	],
}


static func element_ult(element: String, tier: int) -> Dictionary:
	if not ELEMENT_ULTS.has(element):
		return {}
	return ELEMENT_ULTS[element][clampi(tier, 1, 3) - 1]


static func for_class(char_class: String) -> Array:
	return ORDERS.keys().filter(func(o): return ORDERS[o].get("class", "knight") == char_class)


static func is_milestone(n: int) -> bool:
	return n % 5 == 0


static func milestone_at(order: String, n: int) -> Dictionary:
	return ORDERS[order].milestones.get(n, {})


static func minor_at(order: String, n: int) -> Array:
	var minors: Array = ORDERS[order].minors
	var k := n - 1 - (n - 1) / 5  # index among non-milestone points
	return minors[k % minors.size()]


static func has_milestone(alloc: Dictionary, id: String) -> bool:
	for o in ORDERS:
		for n in ORDERS[o].milestones:
			if ORDERS[o].milestones[n].id == id:
				return int(alloc.get(o, 0)) >= n
	return false


static func ultimate(alloc: Dictionary) -> Dictionary:
	## The current R: the highest ultimate reached in any order (only the main order can reach one).
	var best := {}
	for o in ORDERS:
		for n in [75, 50, 25]:
			if int(alloc.get(o, 0)) >= n:
				var m: Dictionary = ORDERS[o].milestones[n].duplicate()
				m["order"] = o
				m["tier"] = n
				if best.is_empty() or n > int(best.tier):
					best = m
				break
	return best


static func ult_def(id: String) -> Dictionary:
	for o in ORDERS:
		for n in ORDERS[o].milestones:
			var m: Dictionary = ORDERS[o].milestones[n]
			if m.id == id and m.get("ult", false):
				var d := m.duplicate()
				d["order"] = o
				return d
	return {}


static func minor_total(alloc: Dictionary, key: String) -> float:
	var t := 0.0
	for o in ORDERS:
		for n in range(1, int(alloc.get(o, 0)) + 1):
			if not is_milestone(n):
				var m := minor_at(o, n)
				if m[0] == key:
					t += float(m[1])
	return t


static func main_order(alloc: Dictionary) -> String:
	for o in ORDERS:
		if int(alloc.get(o, 0)) > SECONDARY_CAP:
			return o
	return ""


static func can_add(order: String, alloc: Dictionary) -> String:
	var n := int(alloc.get(order, 0))
	if n >= PATH_LEN:
		return "This order is complete."
	var main := main_order(alloc)
	if n >= SECONDARY_CAP and main != "" and main != order:
		return "%s is your Main Order — other orders stop at %d points." % [ORDERS[main].name, SECONDARY_CAP]
	return ""
