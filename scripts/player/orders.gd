class_name Orders
## Knight Orders (sub-classes). Each order is a 75-point path:
##   - every 5th point: a signature PASSIVE
##   - points 25, 50, 75: an ULTIMATE (R). Each new one replaces the previous.
##     (the Necromancer also gets an early one at 10: Raise Dead — only while no other order is your Main Order)
##   - other points: small themed bonuses cycling through MINORS
## Knight points = character level. Put points in any order, but only ONE order
## (your Main Order) can go past SECONDARY_CAP — so ultimates only come from it.
## No respec.

const PATH_LEN := 75
const SECONDARY_CAP := 20
const MINI_ULT_AT := 15   # a mini version of the 25-point ultimate from here (with the 15-point passive)

const ORDERS := {
	"bastion": {
		"class": "knight",
		"name": "Bastion Knight", "color": Color(0.55, 0.72, 1.0),
		"desc": "The protector. Heavily armored, holds the line and grows stronger the more damage it absorbs.",
		"minors": [["hp_pct", 0.02, "+2% max health"], ["def", 1.0, "+1 defense"], ["block", 0.02, "Block stops 2% more damage"],
			["max_hp_flat", 3.0, "+3 max health"], ["thorns", 0.015, "Reflect 1.5% of melee damage"]],
		"milestones": {
			5: {"id": "resolve", "name": "Resolve", "desc": "Damage you take or block builds Resolve (up to 100). Each point: +0.3% damage, +0.08 defense. Fades out of combat."},
			10: {"id": "shield_mastery", "name": "Shield Mastery", "desc": "Block lasts 1s longer and reflects 20% of blocked melee damage."},
			15: {"id": "hold_the_line", "name": "Hold the Line", "desc": "Block and Shield Wall cover EVERY direction. Standing still for 0.5s: immune to stuns and roots, Resolve builds twice as fast. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "iron_skin", "name": "Iron Skin", "desc": "Heavy armor no longer slows you, and +10% defense."},
			25: {"id": "rampart", "name": "Rampart", "ult": true, "cd": 22.0, "desc": "ULTIMATE: raise a 9-tile stone wall in front of you for 26s."},
			30: {"id": "unbreakable", "name": "Unbreakable", "desc": "Stuns and roots last half as long. Above 50% health, no single hit can take you below 1 HP (every 30s)."},
			35: {"id": "rally", "name": "Rally", "desc": "Each time Resolve reaches 100, heal 15% of your max health."},
			40: {"id": "shield_slam", "name": "Shield Slam", "desc": "With a shield, basic attacks have a 20% chance to stun for 0.6s."},
			45: {"id": "juggernaut", "name": "Juggernaut", "desc": "Your hits deal extra damage equal to 3% of your max health."},
			50: {"id": "retribution", "name": "Retribution", "ult": true, "cd": 24.0, "desc": "ULTIMATE: release all Resolve in a big shockwave (more Resolve = more damage), stun for 2.5s and become invulnerable for 3.9s."},
			55: {"id": "last_bastion", "name": "Last Bastion", "desc": "Below 30% health: +50% defense."},
			60: {"id": "retaliation", "name": "Retaliation", "desc": "After you block a hit, your next attack deals +60%."},
			65: {"id": "living_fortress", "name": "Living Fortress", "desc": "Dropping below 30% health: become a fortress for 6s — 80% less damage, rooted, enemies around you slowed. (90s cooldown)"},
			70: {"id": "aegis", "name": "Aegis", "desc": "Every 20s you gain a barrier that absorbs 15% of your max health."},
			75: {"id": "citadel", "name": "Citadel", "ult": true, "cd": 45.0, "desc": "ULTIMATE: for 18s take 70% less damage, reflect 65% of every hit, and pull nearby enemies to you, slowed. Resolve maxes out."},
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
			15: {"id": "bleeding_edge", "name": "Bleeding Edge", "desc": "Basic attacks make enemies bleed. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "adrenal_surge", "name": "Adrenal Surge", "desc": "Below 50% health: +15% attack speed."},
			25: {"id": "bloodletting", "name": "Bloodletting", "ult": true, "cd": 18.0, "desc": "ULTIMATE: spend 10% of your current health. For 13s: +65% damage, every hit bleeds, double lifesteal."},
			30: {"id": "feast", "name": "Feast", "desc": "Kills heal you for 6% of your max health."},
			35: {"id": "hemorrhage", "name": "Hemorrhage", "desc": "Bleeding enemies take +20% damage from you."},
			40: {"id": "crimson_frenzy", "name": "Crimson Frenzy", "desc": "Dropping below 20% health: for 4s you can't fall below 1 HP and attack 40% faster. (90s cooldown)"},
			45: {"id": "sanguine_armor", "name": "Sanguine Armor", "desc": "Lifesteal beyond full health becomes a blood barrier (up to 20% of max health)."},
			50: {"id": "exsanguinate", "name": "Exsanguinate", "ult": true, "cd": 22.0, "desc": "ULTIMATE: tear the blood from every enemy nearby: damage equal to 52% of their missing health (+ 2.6x your attack), and heal for all of it."},
			55: {"id": "blood_moon", "name": "Blood Moon", "desc": "Kills leave blood pools for 10s: walk over one to heal 8%; enemies standing in it bleed."},
			60: {"id": "deaths_door", "name": "Death's Door", "desc": "The lower your health, the more damage you deal (up to +60%)."},
			65: {"id": "transfusion", "name": "Transfusion", "desc": "Kills refund half of the health you paid for skills in the last 10s."},
			70: {"id": "vampiric_aura", "name": "Vampiric Aura", "desc": "Enemies near you lose 1% of their max health per second, and you heal that much."},
			75: {"id": "crimson_avatar", "name": "Crimson Avatar", "ult": true, "cd": 50.0, "desc": "ULTIMATE: for 12s deal +78% damage, your attacks hit everything in front of you and lifesteal 39% — and for the first 6s you can't die. When it ends you lose 15% of your current health."},
		},
	},
	"constellation": {
		"class": "knight",
		"name": "Constellation Knight", "color": Color(0.7, 0.75, 1.0),
		"desc": "The mystic. Armor like a night sky; star-form companions fight beside it.",
		"minors": [["summon_dmg", 0.04, "+4% companion damage"], ["summon_hp", 0.04, "+4% companion health"], ["skill_dmg", 0.015, "+1.5% skill damage"],
			["max_hp_flat", 3.0, "+3 max health"], ["cdr", 0.015, "1.5% shorter cooldowns"]],
		"milestones": {
			5: {"id": "comp_hunter", "name": "Star Hunter", "desc": "A star-archer companion follows you and shoots your enemies. Returns 30s after falling."},
			10: {"id": "star_bolt", "name": "Star Bolt", "desc": "Every 4th basic attack also fires a star bolt."},
			15: {"id": "comp_bear", "name": "Star Bear", "desc": "A star-bear companion joins you and draws nearby enemies onto itself. Returns 45s after falling. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "celestial_guidance", "name": "Celestial Guidance", "desc": "Companions deal +30% damage and heal slowly while near you."},
			25: {"id": "call_the_hunt", "name": "Call the Hunt", "ult": true, "cd": 20.0, "desc": "ULTIMATE: your companions are empowered for 15s (double damage, faster) and a volley of 10 star bolts flies at your enemies."},
			30: {"id": "comp_serpent", "name": "Star Serpent", "desc": "A star-serpent companion joins you; its bites poison and root. Returns 40s after falling."},
			35: {"id": "constellation_link", "name": "Constellation Link", "desc": "With all 3 companions alive: +15% damage and defense."},
			40: {"id": "starlight_step", "name": "Starlight Step", "desc": "Movement skills leave a trail of starlight that damages enemies."},
			45: {"id": "twinkle", "name": "Twinkle", "desc": "Fallen companions explode in starlight and return twice as fast."},
			50: {"id": "starbound_blade", "name": "Starbound Blade", "ult": true, "cd": 26.0, "desc": "ULTIMATE: for 18s every hit fires a star bolt and poisons, you gain +20% defense, and companions strike with you."},
			55: {"id": "night_sky", "name": "Night Sky", "desc": "At night: companions deal +50% damage and you deal +15%."},
			60: {"id": "gravity_well", "name": "Gravity Well", "desc": "Star bolts slow; the serpent roots far more often."},
			65: {"id": "starfall", "name": "Starfall", "desc": "Every 20s a star crashes onto a nearby enemy."},
			70: {"id": "zodiac", "name": "Zodiac", "desc": "Companions have double health and share 30% of your armor."},
			75: {"id": "supernova", "name": "Supernova", "ult": true, "cd": 45.0, "desc": "ULTIMATE: after a short charge, a star explodes around you: massive damage, stuns everything nearby for 3s, fully heals your companions."},
		},
	},
	# ================================================================ ARCHER ORDERS
	"sylph": {
		"class": "archer",
		"name": "Sylph Archer", "color": Color(0.55, 0.95, 0.75),
		"desc": "Child of the wind gods and the fae. Wind arrows push and pull, fairies fight beside you.",
		"minors": [["move_spd", 0.01, "+1% move speed"], ["skill_dmg", 0.02, "+2% skill damage"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["cdr", 0.015, "1.5% shorter cooldowns"], ["dodge", 0.01, "+1% dodge"]],
		"milestones": {
			5: {"id": "tailwind", "name": "Tailwind", "desc": "Moving builds wind (up to 5): each +3% move speed and +4% arrow speed and range. Fades when you stand still."},
			10: {"id": "fairy_familiar", "name": "Fairy Familiar", "desc": "A fairy follows you, shoots sparkles at your enemies and heals you when you're out of combat."},
			15: {"id": "gust_shot", "name": "Gust Shot", "desc": "Every 4th basic arrow knocks the target back. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "featherfall", "name": "Featherfall", "desc": "After a movement skill: 1.5s immune to slows, roots and traps."},
			25: {"id": "cyclone", "name": "Cyclone", "ult": true, "cd": 18.0, "desc": "ULTIMATE: a big tornado that pulls enemies in, spins and hurts them for 4s, then flings them away."},
			30: {"id": "will_o_wisp", "name": "Will-o'-Wisp", "desc": "Fairy sparkles have a 25% chance to blind: players for 1s (no skills, half their attacks miss), monsters for 2s (they lose track of you)."},
			35: {"id": "updraft", "name": "Updraft", "desc": "+15% damage while your Tailwind is full."},
			40: {"id": "second_fairy", "name": "Second Fairy", "desc": "A second fairy joins you."},
			45: {"id": "eye_of_storm", "name": "Eye of the Storm", "desc": "25% of enemy projectiles are blown aside before they hit you."},
			50: {"id": "fairy_court", "name": "Fairy Court", "ult": true, "cd": 32.0, "desc": "ULTIMATE: a fairy ring for 14s. Inside it you heal 5% per second and fairies shoot every enemy near it."},
			55: {"id": "fae_shield", "name": "Fae Shield", "desc": "Dropping below 30% health: your fairies shield you for 25% of your max health (60s cooldown)."},
			60: {"id": "gale_force", "name": "Gale Force", "desc": "Enemies you knock back into walls or trees are stunned for 2s."},
			65: {"id": "skys_favor", "name": "Sky's Favor", "desc": "Critical hits call down a gust that hits and pushes everything around the target."},
			70: {"id": "zephyr", "name": "Zephyr", "desc": "+10% move speed and +12% dodge."},
			75: {"id": "wrath_sky_god", "name": "Wrath of the Sky God", "ult": true, "cd": 45.0, "desc": "ULTIMATE: rise into the air for 12s. Melee and traps can't touch you while a heavy storm of wind arrows rains on every enemy near you."},
		},
	},
	"outrider": {
		"class": "archer",
		"name": "Outrider", "color": Color(0.95, 0.7, 0.4),
		"desc": "The horse archer. Ride across the map, shoot at full gallop, run enemies down.",
		"minors": [["horse_hp", 0.04, "+4% horse health"], ["move_spd", 0.01, "+1% move speed"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["max_hp_flat", 3.0, "+3 max health"], ["dodge", 0.01, "+1% dodge"]],
		"milestones": {
			5: {"id": "call_horse", "name": "Call Horse", "desc": "Press F to mount your horse: +60% speed and you shoot at full speed while riding. It takes 25% of the damage aimed at you; if it falls you're thrown off (back in 40s)."},
			10: {"id": "parthian_shot", "name": "Parthian Shot", "desc": "Arrows shot while moving away from the target deal +25% damage."},
			15: {"id": "hooves", "name": "Hooves", "desc": "While riding, your horse kicks enemies behind you. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "barding", "name": "Barding", "desc": "Your horse takes 50% of the damage aimed at you and has 50% more health."},
			25: {"id": "trample", "name": "Trample", "ult": true, "cd": 12.0, "desc": "ULTIMATE: gallop forward, running over and knocking aside everything in your path (heavy damage, 1.5s stun)."},
			30: {"id": "momentum", "name": "Momentum", "desc": "The longer you ride without stopping, the harder you hit (up to +30%)."},
			35: {"id": "horse_jump", "name": "Jump", "desc": "While riding: Space leaps over walls, chasms and traps (5s cooldown). Riding never triggers traps."},
			40: {"id": "rearing", "name": "Rearing", "desc": "Mounting up stuns enemies around you for 1s."},
			45: {"id": "warhorse", "name": "Warhorse", "desc": "Your horse has double health and slowly heals."},
			50: {"id": "nightmare_steed", "name": "Nightmare Steed", "ult": true, "cd": 30.0, "desc": "ULTIMATE: for 14s your horse becomes an undead armored steed that can't be hurt. Every right click blinks you toward the mouse (every 0.5s)."},
			55: {"id": "drive_by", "name": "Drive-by", "desc": "Galloping past enemies slashes them."},
			60: {"id": "unbreakable_bond", "name": "Unbreakable Bond", "desc": "If your horse falls: 4s of invulnerability and +50% speed."},
			65: {"id": "trick_riding", "name": "Trick Riding", "desc": "+18% dodge while riding."},
			70: {"id": "endless_ride", "name": "Endless Ride", "desc": "Skills recharge 50% faster while riding."},
			75: {"id": "dragon_rider", "name": "Dragon Rider", "ult": true, "cd": 40.0, "desc": "ULTIMATE: for 14s your horse becomes a DRAGON that keeps breathing big fireballs at your enemies, and you become extremely fast."},
		},
	},
	"trickster": {
		"class": "archer",
		"name": "Trickster", "color": Color(0.7, 0.45, 0.95),
		"desc": "Traps, poison and deception. The raid saboteur.",
		"minors": [["poison_dmg", 0.03, "+3% poison damage"], ["trap_dmg", 0.04, "+4% trap damage"], ["dodge", 0.01, "+1% dodge"],
			["skill_dmg", 0.02, "+2% skill damage"], ["atk_speed", 0.01, "+1% attack speed"]],
		"milestones": {
			5: {"id": "venom_arrows", "name": "Venom Arrows", "desc": "Basic attacks stack poison on the target (up to 5): more stacks, more damage."},
			10: {"id": "hidden_traps", "name": "Hidden Traps", "desc": "Traps you build deal +40% damage (and in raids the enemy player won't see them)."},
			15: {"id": "quick_setup", "name": "Quick Setup", "desc": "Placing a trap has a 30% chance not to use it up, and one-shot traps have a 50% chance to rearm. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "toxic_mastery", "name": "Toxic Mastery", "desc": "+30% poison damage, and poisoned enemies are slowed."},
			25: {"id": "puppet_show", "name": "Puppet Show", "ult": true, "cd": 14.0, "desc": "ULTIMATE: 3 decoys of you appear where you aim; after 1.5s they burst into poison clouds that ROOT enemies for 1.5s."},
			30: {"id": "trap_arrow", "name": "Trap Arrow", "desc": "Every 6s your next basic arrow roots its target and leaves a web trap where it hits."},
			35: {"id": "decoy_dodge", "name": "Decoy Dodge", "desc": "Movement skills leave a decoy behind that enemies attack for 3s."},
			40: {"id": "contagion", "name": "Contagion", "desc": "Poisoned enemies spread their poison when they die."},
			45: {"id": "rigged", "name": "Rigged", "desc": "Your traps explode when triggered, hurting everything nearby."},
			50: {"id": "mirage_snare", "name": "Mirage Snare", "ult": true, "cd": 24.0, "desc": "ULTIMATE: a fast lantern-imp HUNTS the nearest enemy and bursts on touch: damage, 2s root, and BLIND (players can't use skills and miss half their attacks for 4s; monsters 20s)."},
			55: {"id": "paralysis", "name": "Paralysis", "desc": "At 5 poison stacks the target is paralyzed (stunned 1.5s)."},
			60: {"id": "fake_loot", "name": "Fake Loot", "desc": "You can craft Trick Chests: fake treasure that lures monsters and bursts into poison."},
			65: {"id": "trap_network", "name": "Trap Network", "desc": "When one of your traps goes off, your other traps within 4 tiles go off too."},
			70: {"id": "neurotoxin", "name": "Neurotoxin", "desc": "Poisoned enemies deal 20% less damage."},
			75: {"id": "phantom_titan", "name": "Phantom Titan", "ult": true, "cd": 50.0, "desc": "ULTIMATE: conjure a huge imaginary titan for 20s. It hunts down your enemies (players too) and smashes them for massive damage."},
		},
	},
	# ================================================================ MAGE ORDERS
	"necromancer": {
		"class": "mage",
		"name": "Necromancer", "color": Color(0.55, 0.9, 0.55),
		"desc": "Death magic. Every kill gives you a soul; your ultimate spends souls to raise the strongest creature you have ever killed.",
		"minors": [["summon_dmg", 0.04, "+4% undead damage"], ["summon_hp", 0.04, "+4% undead health"], ["skill_dmg", 0.02, "+2% skill damage"],
			["lifesteal", 0.004, "+0.4% lifesteal"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "soul_harvest", "name": "Soul Harvest", "desc": "Every kill gives you a soul — no limit, and they never fade. Each soul: +2% skill damage (up to +20%). Souls can only be spent by your ultimate (from 10 points). Your basic attacks also heal you for 5% of the damage."},
			10: {"id": "raise_dead", "name": "Raise Dead", "ult": true, "kit_ult": true, "cd": 20.0, "cost": 20,
				"desc": "ULTIMATE: spend souls (20, plus 10 for each undead already with you) to raise the strongest creature you have ever killed (by its health and damage) as your undead. No limit on how many undead you have, but a creature already walking with you isn't raised again: the R picks your strongest kill that isn't risen yet."},
			15: {"id": "bone_armor", "name": "Bone Armor", "desc": "Hit while under 50% health with 10+ souls: a bone barrier worth 20% of your max health (20s cooldown). It doesn't spend souls."},
			20: {"id": "curse_weakness", "name": "Curse of Weakness", "desc": "Enemies you hit deal 15% less damage for 4s."},
			25: {"id": "greater_raise_dead", "name": "Greater Raise Dead", "ult": true, "kit_ult": true, "cd": 20.0, "cost": 20,
				"desc": "ULTIMATE: spend souls (20, plus 10 for each undead already with you) to raise your strongest kill that isn't risen yet, 1.5x stronger than it was (health and damage). No limit on how many undead you have."},
			30: {"id": "corpse_explosion", "name": "Corpse Explosion", "desc": "When one of your undead falls, it explodes, hurting enemies around it."},
			35: {"id": "grave_chill", "name": "Grave Chill", "desc": "Your undead's attacks slow enemies."},
			40: {"id": "unholy_bond", "name": "Unholy Bond", "desc": "Your nearest undead takes 30% of the damage aimed at you."},
			45: {"id": "dark_pact", "name": "Dark Pact", "desc": "Your undead deal 30% more damage."},
			50: {"id": "lord_of_bones", "name": "Lord of Bones", "ult": true, "kit_ult": true, "cd": 20.0, "cost": 20,
				"desc": "ULTIMATE: spend souls (20, plus 10 for each undead already with you) to raise your strongest kill that isn't risen yet, 50% stronger than it was. No limit on how many undead you have."},
			55: {"id": "plague", "name": "Plague", "desc": "Cursed enemies that die spread the curse and a sickness to enemies around them."},
			60: {"id": "grave_pact", "name": "Grave Pact", "desc": "Once every 60s, a killing blow leaves you at 1 health instead."},
			65: {"id": "soul_siphon", "name": "Soul Siphon", "desc": "+2% damage for each of your undead (up to +20%)."},
			70: {"id": "undying_horde", "name": "Undying Horde", "desc": "Your undead have double health and slowly heal."},
			75: {"id": "army_of_the_dead", "name": "Army of the Dead", "ult": true, "kit_ult": true, "cd": 30.0, "cost": 20,
				"desc": "ULTIMATE: spend ALL your souls (a raise costs 20, plus 10 for each undead already with you): your strongest kill that isn't risen yet rises at double strength, plus one more of your next strongest kills for each further raise you can afford. No limit on how many undead you have; a creature already walking with you isn't raised again."},
		},
	},
	"elemental": {
		"class": "mage",
		"name": "Elemental Mage", "color": Color(1.0, 0.6, 0.35),
		"desc": "Master of the elements. At 25 points choose FIRE, WATER or AIR (forever): all your ultimates come from that element.",
		"minors": [["skill_dmg", 0.025, "+2.5% skill damage"], ["atk_speed", 0.015, "+1.5% attack speed"], ["move_spd", 0.01, "+1% move speed"],
			["cdr", 0.015, "1.5% shorter cooldowns"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "elemental_attunement", "name": "Elemental Attunement", "desc": "Skill hits have a 25% chance to burn, chill (slow) or shock (stun). Once you choose an element, always its effect: fire burns, water chills, air shocks."},
			10: {"id": "mana_font", "name": "Mana Font", "desc": "Skills recharge 10% faster."},
			15: {"id": "elemental_shield", "name": "Elemental Shield", "desc": "Every 20s you gain a barrier worth 10% of your max health. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "overload", "name": "Overload", "desc": "Every 5th skill you cast deals +50% damage."},
			25: {"id": "element_1", "name": "Element: First Ultimate", "ult": true, "element_ult": 1, "desc": "Choose FIRE (Fireball), WATER (Tidal Wave) or AIR (Wind Blades). The choice is forever."},
			30: {"id": "elemental_mastery", "name": "Elemental Mastery", "desc": "+15% skill damage."},
			35: {"id": "elemental_weakness", "name": "Elemental Weakness", "desc": "Burned, chilled or shocked enemies take 15% more damage from you."},
			40: {"id": "arcane_flow", "name": "Arcane Flow", "desc": "10% shorter cooldowns."},
			45: {"id": "elemental_ward", "name": "Elemental Ward", "desc": "Above 70% health you take 15% less damage."},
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
			["dodge", 0.01, "+1% dodge"], ["skill_dmg", 0.02, "+2% skill damage"]],
		"milestones": {
			5: {"id": "haste", "name": "Haste", "desc": "Every skill you cast gives +10% move speed for 3s."},
			10: {"id": "slow_touch", "name": "Slow Touch", "desc": "Your basic attacks slow enemies."},
			15: {"id": "temporal_echo", "name": "Temporal Echo", "desc": "20% chance a skill casts itself again 0.5s later, for free. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "borrowed_time", "name": "Borrowed Time", "desc": "Your cooldowns tick 15% faster."},
			25: {"id": "rewind", "name": "Rewind", "ult": true, "cd": 12.0, "desc": "ULTIMATE: jump back to where you were 4s ago, with the health you had then (if it was more) +15%. Short cooldown."},
			30: {"id": "time_slip", "name": "Time Slip", "desc": "20% chance to undo a big hit (more than 15% of your max health)."},
			35: {"id": "accelerate", "name": "Accelerate", "desc": "Kills take 2s off all your skill cooldowns."},
			40: {"id": "decay", "name": "Decay", "desc": "Slowed, rooted or stunned enemies take 20% more damage from you."},
			45: {"id": "foresight", "name": "Foresight", "desc": "After 4s without being hit, you dodge the next attack."},
			50: {"id": "time_bubble", "name": "Time Bubble", "ult": true, "cd": 24.0, "desc": "ULTIMATE: a big dome for 8s: enemies and their projectiles inside it are almost frozen, while you move normally."},
			55: {"id": "paradox", "name": "Paradox", "desc": "Rewind also resets your skill cooldowns."},
			60: {"id": "entropy", "name": "Entropy", "desc": "Your bleeding, burning and poison deal 50% more damage."},
			65: {"id": "stasis", "name": "Stasis", "desc": "Dropping below 20% health: you freeze in time for 2s (nothing can hurt you) and heal 15%. (90s cooldown)"},
			70: {"id": "quickening", "name": "Quickening", "desc": "+15% attack speed and 10% shorter cooldowns."},
			75: {"id": "time_stop", "name": "Time Stop", "ult": true, "cd": 45.0, "desc": "ULTIMATE: for 4s EVERYTHING stops except you: monsters, players, arrows."},
		},
	},
	# ================================================================ ALIEN (sci-fi world). Ultimates have "kit_ult": AlienKit casts them.
	"reptilian": {
		"class": "alien",
		"name": "Reptilian", "color": Color(0.45, 0.85, 0.35),
		"desc": "The brute. Scales, regeneration and raw physical power: hits harder the longer the fight goes.",
		"minors": [["hp_pct", 0.02, "+2% max health"], ["atk_speed", 0.015, "+1.5% attack speed"], ["def", 1.0, "+1 defense"],
			["lifesteal", 0.005, "+0.5% lifesteal"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "hardened_scales", "name": "Hardened Scales", "desc": "+5 defense."},
			10: {"id": "cold_regen", "name": "Cold-Blooded Regeneration", "desc": "After 3s out of combat, regenerate 3% of your max health per second."},
			15: {"id": "predator", "name": "Predator", "desc": "+20% damage against enemies below 50% health. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "tail_sweep", "name": "Tail Sweep", "desc": "Every 6s your next basic attack also sweeps everything around you (80% damage) and knocks it back."},
			25: {"id": "primal_roar", "name": "Primal Roar", "ult": true, "kit_ult": true, "cd": 22.0,
				"desc": "ULTIMATE: a roar that stuns enemies around you for 1.5s. For 8s you deal +40% damage, take 25% less and move 100% faster."},
			30: {"id": "shed_skin", "name": "Shed Skin", "desc": "Dropping below 30% health: shed your skin — remove stuns, roots, slows and poison and heal 20%. (20s cooldown)"},
			35: {"id": "venom_fangs", "name": "Venom Fangs", "desc": "Your basic attacks poison."},
			40: {"id": "ambush", "name": "Ambush", "desc": "After 3s without fighting, your next hit deals +80% and stuns for 0.8s."},
			45: {"id": "thick_hide", "name": "Thick Hide", "desc": "+10% max health and 15% less damage from ranged attacks."},
			50: {"id": "savage_pounce", "name": "Savage Pounce", "ult": true, "kit_ult": true, "cd": 18.0,
				"desc": "ULTIMATE: leap to the mouse (up to 6 tiles) and smash everything around you (5x attack), stunning for 1s. Heal 5% for each enemy hit."},
			55: {"id": "blood_frenzy", "name": "Blood Frenzy", "desc": "Each kill gives +8% attack speed for 6s (stacks up to 5 times)."},
			60: {"id": "crushing_jaws", "name": "Crushing Jaws", "desc": "Basic attacks have a 25% chance to break armor for 3s (+25% damage taken)."},
			65: {"id": "apex", "name": "Apex Predator", "desc": "Below 50% health: +25% damage and +15% move speed."},
			70: {"id": "regrowth", "name": "Regrowth", "desc": "Your regeneration also works in combat, at half speed."},
			75: {"id": "titan_form", "name": "Titan Form", "ult": true, "kit_ult": true, "cd": 45.0,
				"desc": "ULTIMATE: grow huge for 12s: +60% damage, 50% less damage taken, immune to stuns and roots, and your basic attacks hit everything in front of you."},
		},
	},
	"grey": {
		"class": "alien",
		"name": "Grey", "color": Color(0.7, 0.85, 0.95),
		"desc": "The psionic. Fragile but brilliant: mind blasts, barriers, teleports and control over other minds.",
		"minors": [["skill_dmg", 0.02, "+2% skill damage"], ["cdr", 0.006, "0.6% shorter cooldowns"], ["max_hp_flat", 2.0, "+2 max health"],
			["dodge", 0.004, "+0.4% dodge"], ["move_spd", 0.01, "+1% move speed"]],
		"milestones": {
			5: {"id": "psi_barrier", "name": "Psi Barrier", "desc": "Every 15s you gain a barrier that absorbs 10% of your max health."},
			10: {"id": "mind_reading", "name": "Mind Reading", "desc": "+12% dodge: you see attacks coming."},
			15: {"id": "telekinesis", "name": "Telekinetic Strikes", "desc": "Basic attacks deal +10% and push enemies back a little. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "levitation", "name": "Levitation", "desc": "You hover: ground traps and webs can't touch you, +10% move speed."},
			25: {"id": "paralysis_shot", "name": "Paralysis Shot", "ult": true, "kit_ult": true, "cd": 15.0,
				"desc": "ULTIMATE: fire a psionic bolt at the mouse: the first enemy hit is paralysed (stunned) for 5s."},
			30: {"id": "psychic_feedback", "name": "Psychic Feedback", "desc": "Enemies that hit you take 20% of the damage back."},
			35: {"id": "clear_mind", "name": "Clear Mind", "desc": "+15% skill damage while above 70% health."},
			40: {"id": "phase_shift", "name": "Phase Shift", "desc": "Once every 10s, a hit that would hurt you instead teleports you 3 tiles away from the attacker."},
			45: {"id": "dominate", "name": "Dominate", "desc": "Stunned, rooted or slowed enemies take +30% damage from you."},
			50: {"id": "psychic_storm", "name": "Psychic Storm", "ult": true, "kit_ult": true, "cd": 24.0,
				"desc": "ULTIMATE: a psychic storm at the mouse for 6s: every 0.5s it hurts and slows everything inside; the first pulse stuns."},
			55: {"id": "echo_mind", "name": "Echo", "desc": "20% chance a skill doesn't go on cooldown."},
			60: {"id": "mind_shatter", "name": "Mind Shatter", "desc": "Enemies you kill burst in psychic energy, hurting everything near them."},
			65: {"id": "ancient_mind", "name": "Ancient Mind", "desc": "Cooldowns 15% shorter."},
			70: {"id": "astral_projection", "name": "Astral Projection", "desc": "A hit that would kill you instead leaves you at 1 HP and untouchable for 2s. (90s cooldown)"},
			75: {"id": "mothership", "name": "Mothership", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: call the mothership for 8s. Its abduction beam hunts enemies near you: lifted (stunned) and burned heavily. At the end it abducts the weakest one (kills it if not a boss and below 40% health)."},
		},
	},
	"cephalid": {
		"class": "alien",
		"name": "Cephalid", "color": Color(0.85, 0.35, 0.75),
		"desc": "The many-armed. Tentacles that grab and strike several enemies, ink that blinds, toxins that eat away at them.",
		"minors": [["lifesteal", 0.004, "+0.4% lifesteal"], ["poison_dmg", 0.03, "+3% poison damage"], ["dodge", 0.004, "+0.4% dodge"],
			["hp_pct", 0.015, "+1.5% max health"], ["atk_speed", 0.012, "+1.2% attack speed"]],
		"milestones": {
			5: {"id": "eight_arms", "name": "Eight Arms", "desc": "Basic attacks also hit another enemy near your target for 50% damage."},
			10: {"id": "ink_jet", "name": "Ink Jet", "desc": "Dropping below 50% health: an ink cloud slows and weakens enemies around you and you gain +30% speed for 3s. (20s cooldown)"},
			15: {"id": "neurotoxin_suckers", "name": "Neurotoxin Suckers", "desc": "Your basic attacks poison. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "camouflage", "name": "Camouflage", "desc": "After standing still for 2s: +25% dodge, and your next hit deals +50%."},
			25: {"id": "ink_storm", "name": "Ink Storm", "ult": true, "kit_ult": true, "cd": 20.0,
				"desc": "ULTIMATE: a burst of ink: enemies within 5 tiles are heavily slowed and hit 40% softer for 6s, and you are camouflaged (+80% dodge) for 5s."},
			30: {"id": "crushing_grip", "name": "Crushing Grip", "desc": "Your hits have a 15% chance to root for 1s."},
			35: {"id": "regrow_limb", "name": "Regrow", "desc": "Hitting a poisoned enemy heals you 2% of your max health (once per second)."},
			40: {"id": "squeeze", "name": "Squeeze", "desc": "Rooted or stunned enemies take +25% damage from you."},
			45: {"id": "deep_pressure", "name": "Deep Pressure", "desc": "+12% max health and 10% less damage taken."},
			50: {"id": "kraken_grasp", "name": "Kraken's Grasp", "ult": true, "kit_ult": true, "cd": 24.0,
				"desc": "ULTIMATE: giant tentacles burst out at the mouse: everything in a big area is dragged to the centre, rooted for 3s and crushed (4x attack)."},
			55: {"id": "venom_master", "name": "Venom Master", "desc": "Your poisons deal double damage."},
			60: {"id": "chromatophores", "name": "Chromatophores", "desc": "Enemies that hit you have a 15% chance to be dazzled: weakened for 3s."},
			65: {"id": "three_hearts", "name": "Three Hearts", "desc": "A hit that would kill you instead heals you 30%. (60s cooldown)"},
			70: {"id": "arms_everywhere", "name": "Arms Everywhere", "desc": "Eight Arms hits up to 3 extra enemies."},
			75: {"id": "leviathan", "name": "Leviathan", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: become the Leviathan for 12s: huge, 40% less damage taken, and tentacles strike every enemy around you twice a second — each hit poisons and heals you 3%."},
		},
	},
	# ================================================================ ANDROID (sci-fi world). Ultimates have "kit_ult": AndroidKit casts them.
	"juggernaut": {
		"class": "android",
		"name": "Juggernaut", "color": Color(0.95, 0.6, 0.25),
		"desc": "The walking fortress. Heavy plating, energy shields and missiles: it soaks up damage and hits back harder.",
		"minors": [["def", 1.0, "+1 defense"], ["hp_pct", 0.02, "+2% max health"], ["max_hp_flat", 3.0, "+3 max health"],
			["thorns", 0.01, "Reflect 1% of melee damage"], ["atk_speed", 0.012, "+1.2% attack speed"]],
		"milestones": {
			5: {"id": "reinforced_frame", "name": "Reinforced Frame", "desc": "+6 defense."},
			10: {"id": "kinetic_plating", "name": "Kinetic Plating", "desc": "Damage you take charges your plating. Fully charged, your next basic attack deals double damage and knocks back."},
			15: {"id": "steady_platform", "name": "Steady Platform", "desc": "After standing still for 0.5s you take 20% less damage. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "shield_matrix", "name": "Shield Matrix", "desc": "Every 20s you get an energy shield that absorbs 15% of your max health."},
			25: {"id": "missile_barrage", "name": "Missile Barrage", "ult": true, "kit_ult": true, "cd": 18.0,
				"desc": "ULTIMATE: 12 missiles rain down around the mouse over a second."},
			30: {"id": "self_repair", "name": "Self-Repair", "desc": "Below 40% health you repair 2% of your max health per second."},
			35: {"id": "mag_anchor", "name": "Mag Anchor", "desc": "Stuns and roots on you last half as long."},
			40: {"id": "overload_core", "name": "Overload Core", "desc": "When your energy shield breaks it explodes, hurting enemies around you."},
			45: {"id": "heavy_plating", "name": "Heavy Plating", "desc": "+15% max health."},
			50: {"id": "siege_mode", "name": "Siege Mode", "ult": true, "kit_ult": true, "cd": 25.0,
				"desc": "ULTIMATE: lock down for 10s: you can't move, take 50% less damage, deal +80% damage and your basic attacks splash around the target."},
			55: {"id": "retaliation_protocol", "name": "Retaliation Protocol", "desc": "20% of the damage you take is sent back to the attacker."},
			60: {"id": "reactor", "name": "Reactor", "desc": "+15% attack speed while your energy shield is up."},
			65: {"id": "failsafe", "name": "Failsafe", "desc": "A hit that would kill you instead leaves you at 1 HP with a full energy shield. (90s cooldown)"},
			70: {"id": "crushing_weight", "name": "Crushing Weight", "desc": "Your hits slow enemies for 1s."},
			75: {"id": "titan_mech", "name": "Titan Mech", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: climb into a battle mech for 15s: a shield worth your whole max health, +50% damage, and every basic attack also fires a rocket at the target."},
		},
	},
	"infiltrator": {
		"class": "android",
		"name": "Infiltrator", "color": Color(0.55, 0.45, 0.95),
		"desc": "The ghost in the machine. Cloaks, hacks and precise critical strikes: kills before it's seen.",
		"minors": [["dodge", 0.004, "+0.4% dodge"], ["move_spd", 0.012, "+1.2% move speed"], ["atk_speed", 0.015, "+1.5% attack speed"],
			["skill_dmg", 0.015, "+1.5% skill damage"], ["lifesteal", 0.003, "+0.3% lifesteal"]],
		"milestones": {
			5: {"id": "targeting_ai", "name": "Targeting AI", "desc": "+10% critical hit chance."},
			10: {"id": "optical_camo", "name": "Optical Camo", "desc": "After 3s without fighting you blend in: +40% dodge, and your next hit deals +60% and is a critical hit."},
			15: {"id": "disruptor", "name": "Disruptor", "desc": "Your hits have a 12% chance to short-circuit the target: stunned for 0.8s. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "overclocked_legs", "name": "Overclocked Legs", "desc": "+15% move speed."},
			25: {"id": "cloak", "name": "Cloak", "ult": true, "kit_ult": true, "cd": 18.0,
				"desc": "ULTIMATE: vanish for 6s: +90% dodge, +50% move speed, and your next 3 hits are critical hits."},
			30: {"id": "weak_point", "name": "Weak Point Scan", "desc": "+25% damage against enemies above 80% health."},
			35: {"id": "backstab_protocol", "name": "Backstab Protocol", "desc": "+40% damage when you hit an enemy from behind."},
			40: {"id": "evasion_matrix", "name": "Evasion Matrix", "desc": "Dodging an attack makes your next hit a critical hit."},
			45: {"id": "ghost_protocol", "name": "Ghost Protocol", "desc": "Each kill takes 2s off your skill cooldowns."},
			50: {"id": "system_hack", "name": "System Hack", "ult": true, "kit_ult": true, "cd": 22.0,
				"desc": "ULTIMATE: hack every enemy within 5 tiles: stunned for 2s, then for 6s they hit 40% softer, move slower and take 25% more damage."},
			55: {"id": "nanoblades", "name": "Nanoblades", "desc": "Your critical hits make enemies bleed."},
			60: {"id": "phase_dodge", "name": "Phase Dodge", "desc": "+10% dodge."},
			65: {"id": "kill_switch", "name": "Kill Switch", "desc": "Hitting an enemy below 15% health destroys it instantly (not bosses or players)."},
			70: {"id": "afterimage", "name": "Afterimage", "desc": "Once every 12s, a big hit (over 25% of your max health) hits an afterimage instead of you."},
			75: {"id": "assassination_protocol", "name": "Assassination Protocol", "ult": true, "kit_ult": true, "cd": 40.0,
				"desc": "ULTIMATE: flash between up to 5 enemies near the mouse, striking each one for 4x your attack."},
		},
	},
	"exterminator": {
		"class": "android",
		"name": "Exterminator", "color": Color(0.9, 0.2, 0.2),
		"desc": "The relentless hunter. Locks onto a target and never stops: shrugs off slows, rebuilds itself and keeps coming.",
		"minors": [["atk_speed", 0.015, "+1.5% attack speed"], ["def", 1.0, "+1 defense"], ["hp_pct", 0.015, "+1.5% max health"],
			["move_spd", 0.008, "+0.8% move speed"], ["lifesteal", 0.004, "+0.4% lifesteal"]],
		"milestones": {
			5: {"id": "target_lock", "name": "Target Lock", "desc": "The last enemy you hit is your target: +15% damage against it."},
			10: {"id": "relentless", "name": "Relentless", "desc": "Slows don't affect you, and stuns and roots last half as long."},
			15: {"id": "thermal_vision", "name": "Thermal Vision", "desc": "+10% critical hit chance, and +20% damage against enemies below 30% health. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "endoskeleton", "name": "Endoskeleton", "desc": "Dropping below 25% health burns your skin away: +30% damage and 25% less damage taken until you're back above 50%."},
			25: {"id": "turret_mode", "name": "Turret Mode", "ult": true, "kit_ult": true, "cd": 18.0,
				"desc": "ULTIMATE: plant yourself for 6s and become a turret: a stream of fast bullets at the enemy nearest the mouse (or where you aim). Walls, trees and rocks stop the bullets, but they tear through them: buildings take 3x damage and break after a few seconds of fire."},
			30: {"id": "adaptive_armor", "name": "Adaptive Armor", "desc": "Each hit you take gives +1 defense for 8s (up to +10)."},
			35: {"id": "cold_calculation", "name": "Cold Calculation", "desc": "Kills restore 5% of your max health and reset your basic attack."},
			40: {"id": "heavy_arsenal", "name": "Heavy Arsenal", "desc": "+15% damage with a Rail Rifle, Pulse SMG or Rocket Launcher."},
			45: {"id": "no_pain", "name": "No Pain", "desc": "15% less damage taken."},
			50: {"id": "overkill", "name": "Overkill", "ult": true, "kit_ult": true, "cd": 24.0,
				"desc": "ULTIMATE: for 6s you attack 80% faster, your shots pierce and every hit slows."},
			55: {"id": "self_rebuild", "name": "Self-Rebuild", "desc": "Below 50% health you rebuild 1.5% of your max health per second."},
			60: {"id": "intimidation", "name": "Intimidation", "desc": "Enemies within 5 tiles of you hit 15% softer."},
			65: {"id": "reboot", "name": "Reboot", "desc": "A hit that would kill you shuts you down for 2s instead (you can't be hurt), then you restart at 40% health. (120s cooldown)"},
			70: {"id": "exterminate", "name": "Exterminate", "desc": "Your kills make enemies near the victim panic: slowed and weakened for 3s."},
			75: {"id": "total_annihilation", "name": "Total Annihilation", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: rebuild into a war frame for 12s: nothing can stun, root or slow you, +60% damage, 40% less damage taken, and every hit explodes."},
		},
	},
	# ================================================================ HUMAN (sci-fi world). Ultimates have "kit_ult": HumanKit casts them.
	"engineer": {
		"class": "human",
		"name": "Engineer", "color": Color(0.95, 0.8, 0.3),
		"desc": "The builder. Builds robots that fight for you, keeps them running and deploys sentries and giant machines.",
		"minors": [["summon_dmg", 0.04, "+4% robot damage"], ["summon_hp", 0.04, "+4% robot health"], ["cdr", 0.006, "0.6% shorter cooldowns"],
			["def", 1.0, "+1 defense"], ["max_hp_flat", 3.0, "+3 max health"]],
		"milestones": {
			5: {"id": "scrap_bot", "name": "Scrap Bot", "desc": "You build a little melee robot that follows you and fights. If it's destroyed, you rebuild it after 15s."},
			10: {"id": "field_repair", "name": "Field Repair", "desc": "You and your robots regenerate 1% of max health per second."},
			15: {"id": "reinforced_bots", "name": "Reinforced Bots", "desc": "Your robots have 40% more health. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "gunner_bot", "name": "Battle Robot", "desc": "You also build a Battle Robot: a melee robot that leaps onto its target and smashes it."},
			25: {"id": "deploy_sentry", "name": "Deploy Sentry", "ult": true, "kit_ult": true, "cd": 16.0,
				"desc": "ULTIMATE: build a sentry gun at the mouse that shoots your enemies for 20s. Up to 2 at a time."},
			30: {"id": "weapon_upgrades", "name": "Weapon Upgrades", "desc": "Your robots deal 30% more damage."},
			35: {"id": "self_destruct", "name": "Self-Destruct Protocol", "desc": "Your robots explode when destroyed, hurting enemies around them."},
			40: {"id": "salvage", "name": "Salvage", "desc": "Kills heal you and your robots for 5% of max health."},
			45: {"id": "efficient_builds", "name": "Efficient Builds", "desc": "Cooldowns 15% shorter."},
			50: {"id": "titan_bot", "name": "Assemble Titan Bot", "ult": true, "kit_ult": true, "cd": 30.0,
				"desc": "ULTIMATE: assemble a huge battle robot at the mouse that fights for you for 25s."},
			55: {"id": "heavy_bot", "name": "Heavy Bot", "desc": "You also build a big tank robot that draws enemies' attacks."},
			60: {"id": "shield_link", "name": "Shield Link", "desc": "Your nearest robot takes 20% of the damage aimed at you."},
			65: {"id": "emergency_rebuild", "name": "Emergency Rebuild", "desc": "A hit that would kill you instead leaves you at 30% health. (120s cooldown)"},
			70: {"id": "robot_link", "name": "Robot Link", "desc": "+3% damage for each robot you have."},
			75: {"id": "robot_army", "name": "Robot Army", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: 5 combat robots roll out to fight for 20s, and all your robots are fully repaired and deal +50% damage for 20s."},
		},
	},
	"trooper": {
		"class": "human",
		"name": "Trooper", "color": Color(0.9, 0.9, 0.95),
		"desc": "The legion soldier. Armored, drilled and never alone: blaster fire, grenades and a squad that drops in beside you.",
		"minors": [["def", 1.0, "+1 defense"], ["atk_speed", 0.015, "+1.5% attack speed"], ["hp_pct", 0.015, "+1.5% max health"],
			["skill_dmg", 0.015, "+1.5% skill damage"], ["move_spd", 0.008, "+0.8% move speed"]],
		"milestones": {
			5: {"id": "standard_armor", "name": "Standard Armor", "desc": "+5 defense, and +10% damage with a Blaster Carbine."},
			10: {"id": "drilled_aim", "name": "Drilled Aim", "desc": "+10% critical hit chance with a Blaster Carbine, and your shots fly 30% faster."},
			15: {"id": "grenadier", "name": "Grenadier", "desc": "Every 8s your next basic shot carries a grenade that explodes on the target. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "squad_support", "name": "Squad Support", "desc": "A fellow trooper fights beside you. If he falls, another one arrives after 20s."},
			25: {"id": "suppressive_volley", "name": "Suppressive Volley", "ult": true, "kit_ult": true, "cd": 16.0,
				"desc": "ULTIMATE: call a volley of blaster fire down on the mouse area: 18 bolts in 1.5s that slow everything hit."},
			30: {"id": "riot_formation", "name": "Riot Formation", "desc": "15% less damage taken while holding a Riot Shield."},
			35: {"id": "jetpack", "name": "Jetpack", "desc": "+12% move speed, and ground traps and webs can't touch you."},
			40: {"id": "detonators", "name": "Detonators", "desc": "Your grenades deal 50% more damage and stun for 0.5s."},
			45: {"id": "second_squad", "name": "Fireteam", "desc": "A second trooper joins your squad."},
			50: {"id": "drop_pod", "name": "Drop Pod", "ult": true, "kit_ult": true, "cd": 25.0,
				"desc": "ULTIMATE: a drop pod slams down at the mouse (heavy damage and stun) and 3 troopers jump out to fight for 20s."},
			55: {"id": "veteran", "name": "Veteran", "desc": "+15% max health."},
			60: {"id": "focus_fire", "name": "Focus Fire", "desc": "Your squad deals 40% more damage."},
			65: {"id": "last_stand", "name": "Last Stand", "desc": "Below 30% health: +30% attack speed and 20% less damage taken."},
			70: {"id": "squad_leader", "name": "Squad Leader", "desc": "+3% damage for each trooper in your squad."},
			75: {"id": "legion_assault", "name": "Legion Assault", "ult": true, "kit_ult": true, "cd": 50.0,
				"desc": "ULTIMATE: a full squad of 5 troopers drops in for 25s, and you attack 50% faster for 15s."},
		},
	},
	"soldier": {
		"class": "human",
		"name": "Soldier", "color": Color(0.55, 0.75, 0.35),
		"desc": "The gunner. Shotguns, miniguns and flamethrowers turned up to eleven: explosive rounds, ricochets and absurd firepower.",
		"minors": [["atk_speed", 0.015, "+1.5% attack speed"], ["skill_dmg", 0.02, "+2% skill damage"], ["max_hp_flat", 3.0, "+3 max health"],
			["move_spd", 0.01, "+1% move speed"], ["lifesteal", 0.003, "+0.3% lifesteal"]],
		"milestones": {
			5: {"id": "gun_nut", "name": "Gun Nut", "desc": "+15% damage with a Shotgun, Minigun or Flamethrower."},
			10: {"id": "explosive_rounds", "name": "Explosive Rounds", "desc": "Every 4th basic shot explodes, hurting everything near the target."},
			15: {"id": "extended_mag", "name": "Extended Mag", "desc": "+15% attack speed. Also: a MINI version of this sub-class's first ultimate on R, until the real one at 25."},
			20: {"id": "incendiary_ammo", "name": "Incendiary Ammo", "desc": "Your basic shots set enemies on fire."},
			25: {"id": "lead_storm", "name": "Lead Storm", "ult": true, "kit_ult": true, "cd": 18.0,
				"desc": "ULTIMATE: for 6s every basic attack fires 3 times as many shots (a shotgun fires 3 full blasts)."},
			30: {"id": "adrenaline", "name": "Adrenaline", "desc": "Kills give +20% move speed and attack speed for 4s."},
			35: {"id": "ricochet_rounds", "name": "Ricochet", "desc": "Your basic shots bounce to another enemy."},
			40: {"id": "ap_rounds", "name": "AP Rounds", "desc": "+25% damage against armored and shielded enemies."},
			45: {"id": "tough_as_nails", "name": "Tough as Nails", "desc": "+12% max health and 10% less damage taken."},
			50: {"id": "grenade_spam", "name": "Grenade Spam", "ult": true, "kit_ult": true, "cd": 20.0,
				"desc": "ULTIMATE: throw 8 grenades in a fan toward the mouse. Each one explodes."},
			55: {"id": "drum_mag", "name": "Drum Mag", "desc": "Shotguns fire 2 more pellets and miniguns spin up twice as fast."},
			60: {"id": "napalm_mix", "name": "Napalm Mix", "desc": "Your burns and poisons deal 50% more damage."},
			65: {"id": "die_hard", "name": "Die Hard", "desc": "A hit that would kill you instead leaves you at 1 HP and untouchable for 3s. (90s cooldown)"},
			70: {"id": "trigger_happy", "name": "Trigger Happy", "desc": "Every basic hit takes 0.2s off your skill cooldowns."},
			75: {"id": "doomsday_cannon", "name": "Doomsday Cannon", "ult": true, "kit_ult": true, "cd": 45.0,
				"desc": "ULTIMATE: for 8s your basic attacks become huge explosive blasts (double damage, everything near the target is hit)."},
		},
	},
}

# The Elemental Mage's ultimates, by element (chosen at 25 points, forever).
const ELEMENTS := ["fire", "water", "air"]
const ELEMENT_NAMES := {"fire": "Fire", "water": "Water", "air": "Air"}
const ELEMENT_COLORS := {"fire": Color(1.0, 0.5, 0.2), "water": Color(0.35, 0.65, 1.0), "air": Color(0.75, 1.0, 0.9)}
const ELEMENT_ULTS := {
	"fire": [
		{"id": "fireball", "name": "Fireball", "cd": 5.0, "desc": "ULTIMATE: hurl a huge, fast fireball (easy to hit) that hits twice as hard: it explodes, burning everything around."},
		{"id": "meteor", "name": "Meteor", "cd": 18.0, "desc": "ULTIMATE: a meteor crashes where you aim after a moment: massive damage in a big area, stun and burning."},
		{"id": "phoenix_form", "name": "Phoenix Form", "cd": 45.0, "desc": "ULTIMATE: for 14s you fly in flames: melee and traps can't touch you, everything near you burns, and if you'd die, you rise again with half your health."},
	],
	"water": [
		{"id": "tidal_wave", "name": "Tidal Wave", "cd": 10.0, "desc": "ULTIMATE: a wave crashes forward, hitting hard, pushing and slowing everything in a wide line for 6s."},
		{"id": "maelstrom", "name": "Maelstrom", "cd": 18.0, "desc": "ULTIMATE: a big whirlpool for 8s drags enemies to its center, slowing and hurting them."},
		{"id": "deluge", "name": "Deluge", "cd": 40.0, "desc": "ULTIMATE: a giant flood around you: huge damage, every enemy frozen solid for 3s, and you heal 40%."},
	],
	"air": [
		{"id": "wind_blades", "name": "Wind Blades", "cd": 7.0, "desc": "ULTIMATE: a fan of 7 slicing gusts that pass through enemies and ignore ALL armor, and you move 250% faster for 1s."},
		{"id": "thunderstorm", "name": "Thunderstorm", "cd": 22.0, "desc": "ULTIMATE: for 9s lightning strikes the enemies around you again and again, stunning them."},
		{"id": "hurricane", "name": "Eye of the Hurricane", "cd": 40.0, "desc": "ULTIMATE: for 12s a storm whirls around you: you move very fast, enemies near you are hit and thrown back, and their arrows are blown away."},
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
	## Early ultimates (below SECONDARY_CAP, e.g. the Necromancer's Raise Dead at 10) don't count
	## once another order is your Main Order.
	var best := {}
	var main := main_order(alloc)
	for o in ORDERS:
		for n in [75, 50, 25, 10]:
			if not ORDERS[o].milestones.get(n, {}).get("ult", false):
				continue
			if n < SECONDARY_CAP and main != "" and main != o:
				continue
			if int(alloc.get(o, 0)) >= n:
				var m: Dictionary = ORDERS[o].milestones[n].duplicate()
				m["order"] = o
				m["tier"] = n
				if best.is_empty() or n > int(best.tier):
					best = m
				break
	if best.is_empty():   # 15+ points, no ultimate yet: a mini version of the first one (gone at 25)
		var o2 := main
		if o2 == "":
			for o in ORDERS:
				if int(alloc.get(o, 0)) >= MINI_ULT_AT and (o2 == "" or int(alloc.get(o, 0)) > int(alloc.get(o2, 0))):
					o2 = o
		if o2 != "" and int(alloc.get(o2, 0)) >= MINI_ULT_AT and ORDERS[o2].milestones.get(25, {}).get("ult", false):
			best = ORDERS[o2].milestones[25].duplicate()
			best["order"] = o2
			best["tier"] = MINI_ULT_AT
			best["mini"] = true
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
