class_name Skills
## Weapon-class skills for the knight. Each class: a starter active (tier 1, free),
## then more actives + passives unlocked with that class's weapon points.
## Skills only work while you hold a weapon of that class (shield = off-hand).
##
## Active kinds (all implemented in execute()):
##   arc        hit everything in a cone in front          radius, angle, mult, [stun/bleed/knock/slow]
##   multi_arc  several quick arcs                         hits, gap
##   line       piercing strip toward the mouse            length, width
##   around     circle around you                          radius
##   dash       dash toward the mouse, hitting on arrival  distance, radius
##   blink      appear behind the nearest enemy near the mouse, then strike
##   throw      projectile (knife / javelin / axe)         speed, range, [boomerang/root]
##   vault      leap over walls, traps, creatures          distance
##   stance     a timed defensive / offensive state        time
##   launch     send one enemy flying; stunned if it hits something

const CLASSES := ["sword", "spear", "club", "axe", "dagger", "shield"]            # knight
const ARCHER_CLASSES := ["shortbow", "longbow", "crossbow", "sling", "knife", "quiver"]
const MAGE_CLASSES := ["staff", "wand", "scepter", "ritual", "runes", "tome"]
const ALIEN_CLASSES := ["claws", "glaive", "blaster", "psi", "lash", "carapace"]
const ANDROID_CLASSES := ["blade", "fist", "rifle", "smg", "launcher", "shield_gen"]
const MEDIEVAL_CLASSES := CLASSES + ARCHER_CLASSES + MAGE_CLASSES
const HUMAN_CLASSES := ["carbine", "shotgun", "minigun", "flamer", "riot_shield", "drone", "robot", "aircraft"]
const MACHINE_CLASSES := ["drone", "robot", "aircraft"]   # the engineer's machines: the item IS the machine
const SCIFI_CLASSES := ALIEN_CLASSES + ANDROID_CLASSES + HUMAN_CLASSES
const ALL_CLASSES := MEDIEVAL_CLASSES + SCIFI_CLASSES
const CLASS_NAMES := {"sword": "Sword", "spear": "Spear", "club": "Club", "axe": "Axe", "dagger": "Dagger & Claws", "shield": "Shield",
	"shortbow": "Shortbow", "longbow": "Longbow", "crossbow": "Crossbow", "sling": "Sling", "knife": "Hunting Knife", "quiver": "Quiver",
	"staff": "Staff", "wand": "Wand", "scepter": "Scepter", "ritual": "Ritual Dagger", "runes": "Rune Stones", "tome": "Tome",
	"claws": "Bio-Claws", "glaive": "Plasma Glaive", "blaster": "Plasma Blaster", "psi": "Psi Focus", "lash": "Tendril Lash", "carapace": "Carapace",
	"blade": "Mono-Blade", "fist": "Power Fist", "rifle": "Rail Rifle", "smg": "Pulse SMG", "launcher": "Rocket Launcher", "shield_gen": "Shield Generator",
	"carbine": "Carbine", "shotgun": "Shotgun", "minigun": "Minigun", "flamer": "Flamethrower", "riot_shield": "Riot Shield",
	"drone": "Drone", "robot": "Battle Robot", "aircraft": "Aircraft"}
const CLASS_COLORS := {"sword": Color(0.75, 0.8, 0.95), "spear": Color(0.95, 0.85, 0.5), "club": Color(0.75, 0.55, 0.35),
	"axe": Color(0.9, 0.45, 0.35), "dagger": Color(0.6, 0.9, 0.6), "shield": Color(0.55, 0.7, 1.0),
	"shortbow": Color(0.6, 0.9, 0.5), "longbow": Color(0.95, 0.8, 0.45), "crossbow": Color(0.75, 0.75, 0.85),
	"sling": Color(0.75, 0.65, 0.5), "knife": Color(0.9, 0.55, 0.5), "quiver": Color(1.0, 0.55, 0.3),
	"staff": Color(0.55, 0.65, 1.0), "wand": Color(0.85, 0.6, 1.0), "scepter": Color(1.0, 0.85, 0.45),
	"ritual": Color(0.85, 0.25, 0.4), "runes": Color(0.45, 0.9, 0.95), "tome": Color(0.6, 1.0, 0.65),
	"claws": Color(0.55, 0.9, 0.35), "glaive": Color(0.4, 0.85, 1.0), "blaster": Color(1.0, 0.45, 0.6),
	"psi": Color(0.75, 0.6, 1.0), "lash": Color(0.95, 0.4, 0.8), "carapace": Color(0.6, 0.75, 0.45),
	"blade": Color(0.55, 0.95, 1.0), "fist": Color(1.0, 0.65, 0.3), "rifle": Color(0.6, 0.75, 1.0),
	"smg": Color(1.0, 0.9, 0.4), "launcher": Color(1.0, 0.45, 0.35), "shield_gen": Color(0.45, 0.85, 1.0),
	"carbine": Color(0.95, 0.35, 0.3), "shotgun": Color(0.9, 0.7, 0.45), "minigun": Color(0.8, 0.8, 0.85),
	"flamer": Color(1.0, 0.55, 0.15), "riot_shield": Color(0.5, 0.6, 0.75),
	"drone": Color(0.5, 0.9, 1.0), "robot": Color(0.95, 0.8, 0.3), "aircraft": Color(0.7, 0.9, 0.5)}


static func classes_for(char_class: String) -> Array:
	if char_class == "mage":
		return MAGE_CLASSES
	if char_class == "alien":
		return ALIEN_CLASSES
	if char_class == "android":
		return ANDROID_CLASSES
	if char_class == "human":
		return HUMAN_CLASSES
	return ARCHER_CLASSES if char_class == "archer" else CLASSES
# weapon level needed for each tier
const TIER_LEVEL := {1: 1, 2: 2, 3: 4, 4: 7}

const DEFS := {
	# ================================================================ SWORD — balanced, combos, parries
	"cleave": {"class": "sword", "tier": 1, "kind": "arc", "name": "Cleave", "cd": 4.0,
		"radius": 54.0, "angle": 75.0, "mult": 1.5, "desc": "A wide swing hitting everything in front of you."},
	"lunge": {"class": "sword", "tier": 2, "kind": "dash", "name": "Lunge", "cd": 7.0, "move": true,
		"distance": 120.0, "radius": 34.0, "mult": 1.7, "desc": "Dash forward and stab what you reach."},
	"parry": {"class": "sword", "tier": 2, "kind": "stance", "name": "Parry", "cd": 8.0, "time": 0.7,
		"desc": "For 0.7s the next melee hit is cancelled and the attacker is stunned for 1.5s."},
	"whirlwind": {"class": "sword", "tier": 3, "kind": "stance", "name": "Whirlwind", "cd": 12.0, "time": 1.6,
		"radius": 50.0, "mult": 0.6, "desc": "Spin for 1.6s, hitting everything around you again and again. You can move."},
	"finishing_blow": {"class": "sword", "tier": 4, "kind": "arc", "name": "Finishing Blow", "cd": 14.0,
		"radius": 44.0, "angle": 40.0, "mult": 2.0, "execute": 2.5, "desc": "A precise strike. Triple damage against enemies under 30% HP."},
	"sword_edge": {"class": "sword", "tier": 2, "kind": "passive", "name": "Honed Edge", "desc": "+15% damage with swords."},
	"sword_flow": {"class": "sword", "tier": 3, "kind": "passive", "name": "Flowing Strikes", "desc": "Each basic hit in a row is 6% faster (up to 4)."},
	"sword_riposte": {"class": "sword", "tier": 3, "kind": "passive", "name": "Riposte", "desc": "A successful Parry takes 75% off its cooldown and your next hit deals double."},
	"sword_bleed": {"class": "sword", "tier": 4, "kind": "passive", "name": "Serrated", "desc": "Basic hits have a 25% chance to make the target bleed."},
	# ================================================================ SPEAR — reach, control, anti-charge
	"thrust": {"class": "spear", "tier": 1, "kind": "line", "name": "Thrust", "cd": 4.0,
		"length": 110.0, "width": 18.0, "mult": 1.6, "desc": "A long piercing thrust that hits everything in a line."},
	"vault": {"class": "spear", "tier": 2, "kind": "vault", "name": "Vault", "cd": 9.0, "move": true,
		"distance": 110.0, "desc": "Pole-vault toward the mouse — over walls, traps, water edges and creatures."},
	"sweep": {"class": "spear", "tier": 2, "kind": "around", "name": "Sweep", "cd": 8.0,
		"radius": 60.0, "mult": 0.9, "knock": 230.0, "desc": "Swing the spear around you, knocking everything away."},
	"brace": {"class": "spear", "tier": 3, "kind": "stance", "name": "Brace", "cd": 12.0, "time": 3.0,
		"mult": 3.0, "desc": "Plant your spear for 3s: anything that charges or lunges into you is impaled (triple damage, stunned) instead of hitting you."},
	"javelin": {"class": "spear", "tier": 4, "kind": "throw", "name": "Javelin", "cd": 10.0,
		"speed": 520.0, "range": 360.0, "mult": 2.2, "style": "arrow", "desc": "Hurl a javelin. Pierces the first enemy hard."},
	"spear_reach": {"class": "spear", "tier": 2, "kind": "passive", "name": "Long Arm", "desc": "+14 reach with spears."},
	"spear_push": {"class": "spear", "tier": 3, "kind": "passive", "name": "Keep Away", "desc": "Basic hits push enemies back a little."},
	"spear_impale": {"class": "spear", "tier": 3, "kind": "passive", "name": "Impaler", "desc": "+35% damage against moving enemies."},
	"spear_pin": {"class": "spear", "tier": 4, "kind": "passive", "name": "Pinning Throw", "desc": "Javelin roots its target for 1.5s."},
	# ================================================================ CLUB — heavy, stuns, destruction
	"smash": {"class": "club", "tier": 1, "kind": "arc", "name": "Smash", "cd": 5.0,
		"radius": 42.0, "angle": 45.0, "mult": 1.8, "stun": 0.8, "desc": "An overhead smash that stuns."},
	"shockwave": {"class": "club", "tier": 2, "kind": "line", "name": "Shockwave", "cd": 9.0,
		"length": 150.0, "width": 30.0, "mult": 1.1, "stun": 1.0, "desc": "Slam the ground: a stunning wave rolls forward."},
	"wall_breaker": {"class": "club", "tier": 3, "kind": "arc", "name": "Wall Breaker", "cd": 14.0,
		"radius": 40.0, "angle": 35.0, "mult": 2.5, "breaker": true, "desc": "A crushing blow that wrecks enemy buildings: 3.5x your attack damage to enemy walls, doors and defenses in front of you (not the core)."},
	"earthquake": {"class": "club", "tier": 3, "kind": "around", "name": "Earthquake", "cd": 13.0,
		"radius": 80.0, "mult": 1.0, "slow": 2.5, "desc": "The ground shakes: everything around you is hurt and slowed."},
	"launch": {"class": "club", "tier": 4, "kind": "launch", "name": "Launch", "cd": 11.0,
		"radius": 40.0, "mult": 1.4, "knock": 420.0, "desc": "Send one enemy flying. If it hits a wall or tree it's stunned for 2s."},
	"club_concuss": {"class": "club", "tier": 2, "kind": "passive", "name": "Concussion", "desc": "Basic hits have a 15% chance to stun for 0.8s."},
	"club_heavy": {"class": "club", "tier": 3, "kind": "passive", "name": "Heavy Hitter", "desc": "+25% club damage, attacks 10% slower."},
	"club_momentum": {"class": "club", "tier": 3, "kind": "passive", "name": "Pounding", "desc": "Each hit in a row on the same target +10% damage (up to 4)."},
	"club_demolish": {"class": "club", "tier": 4, "kind": "passive", "name": "Demolisher", "desc": "Wall Breaker hits a wider area and recharges 40% faster."},
	# ================================================================ AXE — bleeding, rage, lumberjack
	"chop": {"class": "axe", "tier": 1, "kind": "arc", "name": "Hack", "cd": 4.5,
		"radius": 46.0, "angle": 55.0, "mult": 1.5, "bleed": 4.0, "desc": "A brutal hack that makes enemies bleed."},
	"hurl_axe": {"class": "axe", "tier": 2, "kind": "throw", "name": "Hurl Axe", "cd": 8.0,
		"speed": 380.0, "range": 230.0, "mult": 1.4, "style": "rock", "boomerang": true, "desc": "Throw your axe — it flies out and comes back, hitting on both ways."},
	"berserk": {"class": "axe", "tier": 2, "kind": "stance", "name": "Berserk", "cd": 18.0, "time": 6.0,
		"desc": "For 6s: attack 50% faster and deal 20% more damage, but take 25% more damage."},
	"rend": {"class": "axe", "tier": 3, "kind": "arc", "name": "Rend", "cd": 9.0,
		"radius": 44.0, "angle": 60.0, "mult": 0.8, "bleed": 9.0, "desc": "Tear into enemies: heavy bleeding for a long time."},
	"timber": {"class": "axe", "tier": 4, "kind": "arc", "name": "Timber!", "cd": 13.0,
		"radius": 50.0, "angle": 50.0, "mult": 2.6, "fell": true, "desc": "A giant overhead chop. Also fells any trees in front of you instantly."},
	"axe_rend": {"class": "axe", "tier": 2, "kind": "passive", "name": "Jagged Blade", "desc": "Basic hits make enemies bleed."},
	"axe_lumber": {"class": "axe", "tier": 3, "kind": "passive", "name": "Lumberjack", "desc": "Chop trees twice as fast."},
	"axe_rage": {"class": "axe", "tier": 3, "kind": "passive", "name": "Rage", "desc": "Each hit you take gives +6% damage for 8s (up to 5)."},
	"axe_cleave": {"class": "axe", "tier": 4, "kind": "passive", "name": "Cleaving", "desc": "Basic hits also hit a second nearby enemy for 50%."},
	# ================================================================ DAGGER & CLAWS — fast, mobile, assassin
	"flurry": {"class": "dagger", "tier": 1, "kind": "multi_arc", "name": "Flurry", "cd": 5.0,
		"radius": 34.0, "angle": 45.0, "mult": 0.7, "hits": 3, "gap": 0.12, "desc": "Three lightning-fast strikes."},
	"shadow_step": {"class": "dagger", "tier": 2, "kind": "blink", "name": "Shadow Step", "cd": 9.0, "move": true,
		"range": 200.0, "mult": 1.5, "desc": "Appear behind the enemy nearest the mouse and strike."},
	"throwing_knife": {"class": "dagger", "tier": 2, "kind": "throw", "name": "Throwing Knife", "cd": 4.0,
		"speed": 560.0, "range": 300.0, "mult": 1.0, "style": "arrow", "desc": "A quick thrown knife. Carries your weapon coatings."},
	"evasion": {"class": "dagger", "tier": 3, "kind": "stance", "name": "Evasion", "cd": 14.0, "time": 2.0,
		"desc": "For 2s you dodge every attack and move 30% faster."},
	"backstab": {"class": "dagger", "tier": 4, "kind": "arc", "name": "Backstab", "cd": 10.0,
		"radius": 34.0, "angle": 40.0, "mult": 1.6, "behind": 3.0, "desc": "Massive damage if you hit the enemy from behind."},
	"dagger_venom": {"class": "dagger", "tier": 2, "kind": "passive", "name": "Venomous", "desc": "Weapon coatings last twice as long."},
	"dagger_swift": {"class": "dagger", "tier": 3, "kind": "passive", "name": "Light Feet", "desc": "+10% move speed while holding a dagger."},
	"dagger_crit": {"class": "dagger", "tier": 3, "kind": "passive", "name": "Assassin", "desc": "Basic hits from behind deal double."},
	"dagger_traps": {"class": "dagger", "tier": 4, "kind": "passive", "name": "Trapper's Eye", "desc": "Holding a dagger, traps and webs can't hurt or slow you."},
	# ================================================================ SHIELD (off-hand) — defense, utility
	"block": {"class": "shield", "tier": 1, "kind": "stance", "name": "Block", "cd": 6.0, "time": 2.0,
		"desc": "For 2s, hits from the front deal 70% less and projectiles from the front are stopped."},
	"shield_bash": {"class": "shield", "tier": 2, "kind": "dash", "name": "Shield Bash", "cd": 8.0, "move": true,
		"distance": 70.0, "radius": 32.0, "mult": 0.8, "stun": 1.2, "desc": "Short dash, stunning what you slam into."},
	"shield_wall": {"class": "shield", "tier": 3, "kind": "stance", "name": "Shield Wall", "cd": 14.0, "time": 4.0,
		"desc": "For 4s nothing gets through from the front — you're slower, but untouchable from that side."},
	"reflect": {"class": "shield", "tier": 3, "kind": "stance", "name": "Reflect", "cd": 12.0, "time": 2.5,
		"desc": "For 2.5s projectiles from the front bounce back at whoever threw them."},
	"charge": {"class": "shield", "tier": 4, "kind": "dash", "name": "Charge", "cd": 12.0, "move": true,
		"distance": 200.0, "radius": 36.0, "mult": 1.0, "knock": 260.0, "stun": 0.8, "desc": "Bulldoze forward, knocking everything aside."},
	"shield_bulwark": {"class": "shield", "tier": 2, "kind": "passive", "name": "Bulwark", "desc": "+4 defense while holding a shield."},
	"shield_spikes": {"class": "shield", "tier": 3, "kind": "passive", "name": "Spiked Rim", "desc": "Melee attackers take 30% of the damage they deal you."},
	"shield_steady": {"class": "shield", "tier": 3, "kind": "passive", "name": "Steadfast", "desc": "Can't be stunned or rooted while blocking."},
	"shield_quick": {"class": "shield", "tier": 4, "kind": "passive", "name": "Quick Guard", "desc": "Block recharges 40% faster and covers a wider arc."},
	# ================================================================ ARCHER: SHORTBOW — fast, mobile, kiting
	# "shot": count, spread, gap (one after another), pierce, bounce, explode, delay (aim time), back (hop back first)
	"quickdraw": {"class": "shortbow", "tier": 1, "kind": "shot", "name": "Quickdraw", "cd": 4.0,
		"count": 3, "gap": 0.12, "mult": 0.6, "speed": 520.0, "range": 230.0, "desc": "Three arrows in quick succession."},
	"rolling_shot": {"class": "shortbow", "tier": 2, "kind": "shot", "name": "Rolling Shot", "cd": 7.0, "move": true,
		"back": 110.0, "mult": 1.3, "speed": 540.0, "range": 240.0, "desc": "Roll away from the mouse, then fire a strong arrow at it."},
	"scatter_shot": {"class": "shortbow", "tier": 2, "kind": "shot", "name": "Scatter Shot", "cd": 7.0,
		"count": 5, "spread": 50.0, "mult": 0.6, "speed": 500.0, "range": 200.0, "desc": "A fan of five arrows."},
	"crippling_shot": {"class": "shortbow", "tier": 3, "kind": "shot", "name": "Crippling Shot", "cd": 8.0,
		"mult": 1.1, "slow": 2.5, "pierce": true, "speed": 560.0, "range": 260.0, "desc": "A piercing arrow that slows everything it passes through."},
	"barrage": {"class": "shortbow", "tier": 4, "kind": "stance", "name": "Barrage", "cd": 14.0, "time": 2.5, "mult": 0.5,
		"desc": "For 2.5s you fire at the nearest enemy every 0.22s. You can keep moving."},
	"sb_swift": {"class": "shortbow", "tier": 2, "kind": "passive", "name": "Fleet Foot", "desc": "+10% move speed with a shortbow."},
	"sb_kite": {"class": "shortbow", "tier": 3, "kind": "passive", "name": "Run and Gun", "desc": "With a shortbow you shoot the nearest enemy while walking."},
	"sb_ricochet": {"class": "shortbow", "tier": 3, "kind": "passive", "name": "Ricochet", "desc": "Basic arrows have a 25% chance to bounce to a second enemy."},
	"sb_crit": {"class": "shortbow", "tier": 4, "kind": "passive", "name": "Keen Eye", "desc": "+12% critical hit chance with a shortbow."},
	# ================================================================ LONGBOW — range, precision
	"power_shot": {"class": "longbow", "tier": 1, "kind": "shot", "name": "Power Shot", "cd": 5.0,
		"delay": 0.35, "mult": 2.0, "pierce": true, "speed": 640.0, "range": 380.0, "desc": "Draw deep and loose an arrow that pierces everything in a line."},
	"arrow_rain": {"class": "longbow", "tier": 2, "kind": "rain", "name": "Arrow Rain", "cd": 9.0,
		"count": 8, "radius": 64.0, "time": 1.2, "mult": 0.45, "range": 330.0, "desc": "Arrows rain down on an area for 1.2s."},
	"pinning_shot": {"class": "longbow", "tier": 2, "kind": "shot", "name": "Pinning Shot", "cd": 8.0,
		"mult": 1.3, "root": 1.8, "speed": 600.0, "range": 340.0, "desc": "Pins the first enemy hit to the ground."},
	"eagle_eye": {"class": "longbow", "tier": 3, "kind": "stance", "name": "Eagle Eye", "cd": 16.0, "time": 6.0,
		"desc": "For 6s: +40% range and +25% basic damage."},
	"heartseeker": {"class": "longbow", "tier": 4, "kind": "shot", "name": "Heartseeker", "cd": 15.0,
		"delay": 0.9, "mult": 4.0, "pierce": true, "speed": 820.0, "range": 600.0, "desc": "A long, careful aim... then a devastating arrow across the screen."},
	"lb_range": {"class": "longbow", "tier": 2, "kind": "passive", "name": "Long Draw", "desc": "+60 range with a longbow."},
	"lb_steady": {"class": "longbow", "tier": 3, "kind": "passive", "name": "Steady Aim", "desc": "Standing still for 1s: +20% damage."},
	"lb_pierce": {"class": "longbow", "tier": 3, "kind": "passive", "name": "Bodkin Points", "desc": "Basic arrows pierce through enemies."},
	"lb_weakspot": {"class": "longbow", "tier": 4, "kind": "passive", "name": "Weak Spot", "desc": "15% chance for longbow arrows to crit for 2.5x."},
	# ================================================================ CROSSBOW — heavy burst
	"heavy_bolt": {"class": "crossbow", "tier": 1, "kind": "shot", "name": "Heavy Bolt", "cd": 5.0,
		"mult": 2.0, "knock": 260.0, "speed": 700.0, "range": 280.0, "desc": "A bolt that knocks enemies back. Into a wall, and they're stunned."},
	"explosive_bolt": {"class": "crossbow", "tier": 2, "kind": "shot", "name": "Explosive Bolt", "cd": 9.0,
		"explode": 56.0, "mult": 1.5, "speed": 620.0, "range": 280.0, "desc": "Explodes on impact, hitting everything nearby."},
	"bolt_volley": {"class": "crossbow", "tier": 2, "kind": "shot", "name": "Bolt Volley", "cd": 8.0,
		"count": 3, "spread": 18.0, "mult": 1.0, "speed": 680.0, "range": 270.0, "desc": "Three bolts at once."},
	"armor_breaker": {"class": "crossbow", "tier": 3, "kind": "shot", "name": "Armor Breaker", "cd": 10.0,
		"mult": 1.4, "sunder": 6.0, "speed": 700.0, "range": 280.0, "desc": "Shatters shields and armor: the target takes 25% more damage for 6s."},
	"grapple_bolt": {"class": "crossbow", "tier": 4, "kind": "shot", "name": "Grapple Bolt", "cd": 10.0, "move": true,
		"mult": 1.0, "pull": true, "speed": 760.0, "range": 300.0, "desc": "Fire a bolt on a line and pull yourself to whatever it hits."},
	"cb_heavy": {"class": "crossbow", "tier": 2, "kind": "passive", "name": "Heavy Draw", "desc": "+20% damage with a crossbow."},
	"cb_reload": {"class": "crossbow", "tier": 3, "kind": "passive", "name": "Quick Reload", "desc": "Crossbows fire 15% faster."},
	"cb_stun": {"class": "crossbow", "tier": 3, "kind": "passive", "name": "Thunk", "desc": "Basic bolts have a 15% chance to stun for 0.6s."},
	"cb_pen": {"class": "crossbow", "tier": 4, "kind": "passive", "name": "Penetrator", "desc": "Basic bolts break shields and armor for 1.5s."},
	# ================================================================ SLING — cheap, crowd control
	"skipping_stone": {"class": "sling", "tier": 1, "kind": "shot", "name": "Skipping Stone", "cd": 4.0,
		"mult": 0.9, "bounce": 3, "style": "rock", "speed": 460.0, "range": 210.0, "desc": "A stone that bounces between up to 4 enemies."},
	"concussion_stone": {"class": "sling", "tier": 2, "kind": "shot", "name": "Concussion", "cd": 8.0,
		"mult": 1.0, "stun": 1.4, "style": "rock", "speed": 480.0, "range": 220.0, "desc": "A heavy stone to the head: stuns."},
	"pebble_spray": {"class": "sling", "tier": 2, "kind": "shot", "name": "Pebble Spray", "cd": 7.0,
		"count": 7, "spread": 70.0, "mult": 0.4, "slow": 1.2, "style": "rock", "speed": 440.0, "range": 170.0, "desc": "A spray of pebbles that slows."},
	"boulder_toss": {"class": "sling", "tier": 3, "kind": "rain", "name": "Boulder Toss", "cd": 10.0,
		"count": 1, "radius": 52.0, "mult": 2.2, "stun": 0.8, "range": 260.0, "desc": "Lob a big rock: area damage and a stun."},
	"hailstorm": {"class": "sling", "tier": 4, "kind": "rain", "name": "Hailstorm", "cd": 14.0,
		"count": 12, "radius": 90.0, "time": 1.5, "mult": 0.45, "slow": 1.0, "range": 280.0, "desc": "A storm of stones over a wide area."},
	"sl_daze": {"class": "sling", "tier": 2, "kind": "passive", "name": "Daze", "desc": "Basic stones slow for 0.6s."},
	"sl_bounce": {"class": "sling", "tier": 3, "kind": "passive", "name": "Bank Shot", "desc": "Basic stones bounce once to a nearby enemy."},
	"sl_quick": {"class": "sling", "tier": 3, "kind": "passive", "name": "Quick Whirl", "desc": "Slings fire 15% faster."},
	"sl_heavy": {"class": "sling", "tier": 4, "kind": "passive", "name": "River Stones", "desc": "Basic stones have a 10% chance to stun."},
	# ================================================================ HUNTING KNIFE — up-close escapes
	"slash": {"class": "knife", "tier": 1, "kind": "arc", "name": "Slash", "cd": 4.0,
		"radius": 38.0, "angle": 60.0, "mult": 1.4, "desc": "A quick slash in front of you."},
	"kick_back": {"class": "knife", "tier": 2, "kind": "kickback", "name": "Kick Back", "cd": 8.0, "move": true,
		"radius": 40.0, "angle": 70.0, "mult": 0.6, "knock": 320.0, "distance": 110.0, "desc": "Kick enemies away and leap back."},
	"gut": {"class": "knife", "tier": 2, "kind": "arc", "name": "Gut", "cd": 7.0,
		"radius": 34.0, "angle": 45.0, "mult": 0.9, "bleed": 6.0, "desc": "A deep cut that bleeds."},
	"hamstring": {"class": "knife", "tier": 3, "kind": "arc", "name": "Hamstring", "cd": 8.0,
		"radius": 34.0, "angle": 45.0, "mult": 1.1, "slow": 3.0, "desc": "Cut the legs: slowed for 3s."},
	"flip_strike": {"class": "knife", "tier": 4, "kind": "blink", "name": "Flip Strike", "cd": 10.0, "move": true,
		"range": 200.0, "mult": 1.8, "desc": "Flip behind the enemy nearest the mouse and stab."},
	"kn_edge": {"class": "knife", "tier": 2, "kind": "passive", "name": "Skinner", "desc": "+15% damage with a hunting knife."},
	"kn_bleed": {"class": "knife", "tier": 3, "kind": "passive", "name": "Serrated Knife", "desc": "Knife hits have a 25% chance to bleed."},
	"kn_evade": {"class": "knife", "tier": 3, "kind": "passive", "name": "Nimble", "desc": "+12% dodge while holding a knife."},
	"kn_quick": {"class": "knife", "tier": 4, "kind": "passive", "name": "Flick", "desc": "Knife attacks 15% faster."},
	# ================================================================ QUIVER (off-hand) — special arrows, used up
	"fire_arrow": {"class": "quiver", "tier": 1, "kind": "shot", "name": "Fire Arrow", "cd": 5.0, "ammo": "fire_arrows",
		"mult": 1.2, "explode": 44.0, "bleed": 4.0, "color": [1.0, 0.5, 0.15], "speed": 540.0, "range": 260.0, "desc": "Bursts into flames, burning everything nearby. Uses Fire Arrows."},
	"poison_arrow": {"class": "quiver", "tier": 2, "kind": "shot", "name": "Poison Arrow", "cd": 6.0, "ammo": "poison_arrows",
		"mult": 0.8, "poison": 6.0, "color": [0.6, 0.3, 0.9], "speed": 540.0, "range": 260.0, "desc": "Heavy poison for 6s. Uses Poison Arrows."},
	"frost_arrow": {"class": "quiver", "tier": 2, "kind": "shot", "name": "Frost Arrow", "cd": 7.0, "ammo": "frost_arrows",
		"mult": 0.9, "explode": 44.0, "slow": 3.0, "color": [0.6, 0.85, 1.0], "speed": 540.0, "range": 260.0, "desc": "A burst of cold that slows everything nearby. Uses Frost Arrows."},
	"net_arrow": {"class": "quiver", "tier": 3, "kind": "shot", "name": "Net Arrow", "cd": 9.0, "ammo": "net_arrows",
		"mult": 0.5, "explode": 44.0, "root": 2.5, "color": [0.9, 0.9, 0.85], "speed": 520.0, "range": 250.0, "desc": "A net bursts out and roots everything nearby. Uses Net Arrows."},
	"tracer_arrow": {"class": "quiver", "tier": 4, "kind": "shot", "name": "Tracer Arrow", "cd": 8.0, "ammo": "tracer_arrows",
		"mult": 0.6, "sunder": 8.0, "color": [1.0, 0.9, 0.4], "speed": 620.0, "range": 320.0, "desc": "Marks the target: +25% damage taken and armor broken for 8s. Uses Tracer Arrows."},
	"qv_spare": {"class": "quiver", "tier": 2, "kind": "passive", "name": "Frugal", "desc": "30% chance a special arrow isn't used up."},
	"qv_potent": {"class": "quiver", "tier": 3, "kind": "passive", "name": "Potent Tips", "desc": "Special arrow effects last 30% longer."},
	"qv_draw": {"class": "quiver", "tier": 3, "kind": "passive", "name": "Practiced Draw", "desc": "+10% attack speed with a quiver."},
	"qv_bundle": {"class": "quiver", "tier": 4, "kind": "passive", "name": "Fletcher", "desc": "Crafting special arrows makes 50% more."},
	# ================================================================ STAFF (two hands) — big area spells
	"arcane_burst": {"class": "staff", "tier": 1, "kind": "rain", "name": "Arcane Burst", "cd": 5.0,
		"count": 1, "radius": 54.0, "mult": 1.2, "range": 260.0, "color": [0.55, 0.65, 1.0], "desc": "Arcane force bursts where you aim, hitting everything there."},
	"force_wave": {"class": "staff", "tier": 2, "kind": "arc", "name": "Force Wave", "cd": 8.0,
		"radius": 80.0, "angle": 60.0, "mult": 0.8, "knock": 280.0, "desc": "A wave of force that throws enemies away."},
	"frost_nova": {"class": "staff", "tier": 2, "kind": "around", "name": "Frost Nova", "cd": 9.0,
		"radius": 72.0, "mult": 0.6, "slow": 2.5, "root": 0.8, "desc": "A ring of frost around you: freezes enemies in place for a moment, then slows them."},
	"arcane_orb": {"class": "staff", "tier": 3, "kind": "shot", "name": "Arcane Orb", "cd": 9.0,
		"mult": 1.1, "pierce": true, "hit_r": 13.0, "slow": 1.0, "style": "orb", "color": [0.6, 0.6, 1.0], "speed": 240.0, "range": 340.0,
		"desc": "A slow, big orb that passes through everything in its way."},
	"arcane_comet": {"class": "staff", "tier": 4, "kind": "rain", "name": "Arcane Comet", "cd": 15.0,
		"count": 1, "radius": 80.0, "mult": 2.4, "stun": 1.0, "range": 300.0, "color": [0.7, 0.6, 1.0], "desc": "Call down a comet: huge damage in a wide area and a stun."},
	"st_power": {"class": "staff", "tier": 2, "kind": "passive", "name": "Channeling", "desc": "+15% damage with a staff."},
	"st_wide": {"class": "staff", "tier": 3, "kind": "passive", "name": "Wide Weave", "desc": "Staff area spells are 20% bigger."},
	"st_reach": {"class": "staff", "tier": 3, "kind": "passive", "name": "Far Sight", "desc": "+40 range with a staff."},
	"st_focus": {"class": "staff", "tier": 4, "kind": "passive", "name": "Focus", "desc": "Standing still for 1s: staff spells deal +25%."},
	# ================================================================ WAND — fast, precise
	"magic_missiles": {"class": "wand", "tier": 1, "kind": "shot", "name": "Magic Missiles", "cd": 4.0,
		"count": 3, "gap": 0.12, "mult": 0.6, "style": "orb", "color": [0.85, 0.6, 1.0], "speed": 560.0, "range": 270.0, "desc": "Three quick missiles toward the mouse."},
	"chain_spark": {"class": "wand", "tier": 2, "kind": "shot", "name": "Chain Spark", "cd": 7.0,
		"mult": 0.9, "bounce": 3, "style": "orb", "color": [1.0, 0.95, 0.5], "speed": 620.0, "range": 240.0, "desc": "A spark that jumps between up to 4 enemies."},
	"blink": {"class": "wand", "tier": 2, "kind": "teleport", "name": "Blink", "cd": 8.0, "move": true,
		"distance": 150.0, "desc": "Teleport toward the mouse (over walls, traps and creatures)."},
	"disintegrate": {"class": "wand", "tier": 3, "kind": "line", "name": "Disintegrate", "cd": 9.0,
		"length": 260.0, "width": 14.0, "mult": 1.8, "desc": "An instant beam that hits everything in a long line."},
	"spellstorm": {"class": "wand", "tier": 4, "kind": "stance", "name": "Spellstorm", "cd": 14.0, "time": 2.5, "mult": 0.55,
		"desc": "For 2.5s your wand fires at the nearest enemy every 0.2s. You can keep moving."},
	"wd_quick": {"class": "wand", "tier": 2, "kind": "passive", "name": "Quick Flick", "desc": "Wands attack 15% faster."},
	"wd_mana": {"class": "wand", "tier": 3, "kind": "passive", "name": "Mana Tap", "desc": "Wand hits shave 0.2s off your skill cooldowns."},
	"wd_pierce": {"class": "wand", "tier": 3, "kind": "passive", "name": "Piercing Bolts", "desc": "Wand bolts pass through enemies."},
	"wd_crit": {"class": "wand", "tier": 4, "kind": "passive", "name": "Precision", "desc": "+10% critical hit chance with a wand."},
	# ================================================================ SCEPTER — the battlemage, up close
	"arcane_slash": {"class": "scepter", "tier": 1, "kind": "arc", "name": "Arcane Slash", "cd": 4.0,
		"radius": 50.0, "angle": 70.0, "mult": 1.5, "desc": "A sweeping arc of arcane energy in front of you."},
	"power_strike": {"class": "scepter", "tier": 2, "kind": "arc", "name": "Power Strike", "cd": 8.0,
		"radius": 40.0, "angle": 40.0, "mult": 2.0, "stun": 1.0, "desc": "A charged blow that stuns."},
	"spell_shield": {"class": "scepter", "tier": 2, "kind": "barrier", "name": "Spell Shield", "cd": 14.0,
		"shield": 0.2, "desc": "A shield of light absorbs damage worth 20% of your max health."},
	"blink_strike": {"class": "scepter", "tier": 3, "kind": "blink", "name": "Blink Strike", "cd": 10.0, "move": true,
		"range": 220.0, "mult": 1.8, "desc": "Blink behind the enemy nearest the mouse and strike."},
	"arcane_shockwave": {"class": "scepter", "tier": 4, "kind": "around", "name": "Arcane Shockwave", "cd": 14.0,
		"radius": 90.0, "mult": 2.0, "knock": 260.0, "desc": "Slam the scepter down: a shockwave hits and throws back everything around you."},
	"sc_edge": {"class": "scepter", "tier": 2, "kind": "passive", "name": "Empowered", "desc": "+15% damage with a scepter."},
	"sc_charge": {"class": "scepter", "tier": 3, "kind": "passive", "name": "Spell Charge", "desc": "Scepter hits shave 0.3s off your skill cooldowns."},
	"sc_ward": {"class": "scepter", "tier": 3, "kind": "passive", "name": "Warding", "desc": "+3 defense with a scepter."},
	"sc_surge": {"class": "scepter", "tier": 4, "kind": "passive", "name": "Surge", "desc": "Every 4th scepter hit releases an arcane burst around the target."},
	# ================================================================ RITUAL DAGGER — blood magic
	"siphon": {"class": "ritual", "tier": 1, "kind": "arc", "name": "Siphon", "cd": 5.0,
		"radius": 36.0, "angle": 50.0, "mult": 1.3, "drain": 0.5, "desc": "A cut that heals you for half the damage."},
	"hex": {"class": "ritual", "tier": 2, "kind": "shot", "name": "Hex", "cd": 8.0,
		"mult": 0.6, "weaken": 6.0, "slow": 1.5, "style": "orb", "color": [0.7, 0.2, 0.6], "speed": 480.0, "range": 260.0,
		"desc": "Curse an enemy: it deals 15% less damage and is slowed."},
	"blood_pact": {"class": "ritual", "tier": 2, "kind": "stance", "name": "Blood Pact", "cd": 16.0, "time": 6.0, "hp_cost": 0.1,
		"desc": "Pay 10% of your max health: +30% damage for 6s."},
	"soul_rend": {"class": "ritual", "tier": 3, "kind": "arc", "name": "Soul Rend", "cd": 8.0,
		"radius": 38.0, "angle": 55.0, "mult": 1.0, "bleed": 6.0, "drain": 0.3, "desc": "A deep ritual cut: bleeds, and heals you a little."},
	"sacrifice": {"class": "ritual", "tier": 4, "kind": "around", "name": "Sacrifice", "cd": 14.0, "hp_cost": 0.15,
		"radius": 80.0, "mult": 2.6, "drain": 0.4, "desc": "Pay 15% of your max health: blood bursts from you, hitting everything around, and you heal 40% of the damage."},
	"rd_drain": {"class": "ritual", "tier": 2, "kind": "passive", "name": "Bloodthirst", "desc": "Ritual dagger hits heal you for 5% of the damage."},
	"rd_quick": {"class": "ritual", "tier": 3, "kind": "passive", "name": "Quick Rites", "desc": "Ritual daggers attack 15% faster."},
	"rd_curse": {"class": "ritual", "tier": 3, "kind": "passive", "name": "Lingering Curse", "desc": "Ritual dagger hits make enemies deal 15% less damage for 2s."},
	"rd_blood": {"class": "ritual", "tier": 4, "kind": "passive", "name": "Blood Magic", "desc": "+20% damage while under 50% health."},
	# ================================================================ RUNE STONES — thrown and placed runes
	"explosive_rune": {"class": "runes", "tier": 1, "kind": "rain", "name": "Explosive Rune", "cd": 5.0,
		"count": 1, "radius": 50.0, "mult": 1.6, "range": 240.0, "color": [0.45, 0.9, 0.95], "desc": "Throw a rune that explodes where it lands."},
	"frost_rune": {"class": "runes", "tier": 2, "kind": "rain", "name": "Frost Rune", "cd": 8.0,
		"count": 1, "radius": 60.0, "mult": 0.9, "slow": 3.0, "root": 1.0, "range": 240.0, "color": [0.6, 0.85, 1.0], "desc": "A rune of ice: roots, then slows everything nearby."},
	"rune_trap": {"class": "runes", "tier": 2, "kind": "rune_trap", "name": "Rune Trap", "cd": 6.0,
		"radius": 50.0, "mult": 2.0, "stun": 1.0, "range": 200.0, "desc": "Place a hidden rune (up to 3). The first enemy that steps near it sets it off: damage and a stun."},
	"rune_ward": {"class": "runes", "tier": 3, "kind": "barrier", "name": "Rune of Warding", "cd": 14.0,
		"shield": 0.15, "slow_around": 80.0, "desc": "Runes circle you: a shield worth 15% of your max health, and enemies near you are slowed."},
	"rune_storm": {"class": "runes", "tier": 4, "kind": "rain", "name": "Rune Storm", "cd": 14.0,
		"count": 8, "radius": 90.0, "time": 1.5, "mult": 0.7, "range": 280.0, "color": [0.45, 0.9, 0.95], "desc": "A storm of exploding runes over a wide area."},
	"rn_power": {"class": "runes", "tier": 2, "kind": "passive", "name": "Carved Deep", "desc": "+15% damage with rune stones."},
	"rn_range": {"class": "runes", "tier": 3, "kind": "passive", "name": "Long Throw", "desc": "+40 range with rune stones."},
	"rn_chill": {"class": "runes", "tier": 3, "kind": "passive", "name": "Frost Etching", "desc": "Rune explosions also slow."},
	"rn_mines": {"class": "runes", "tier": 4, "kind": "passive", "name": "Minefield", "desc": "Up to 5 rune traps, and they hit 30% harder."},
	# ================================================================ TOME (off-hand) — protection and control
	# ================================================================ ALIEN: BIO-CLAWS — fast, savage, bleeding
	"lacerate": {"class": "claws", "tier": 1, "kind": "multi_arc", "name": "Lacerate", "cd": 4.5,
		"radius": 40.0, "angle": 60.0, "mult": 0.6, "hits": 3, "gap": 0.1, "bleed": 3.0, "desc": "Three savage slashes that make enemies bleed."},
	"pounce": {"class": "claws", "tier": 2, "kind": "dash", "name": "Pounce", "cd": 8.0, "move": true,
		"distance": 150.0, "radius": 40.0, "mult": 1.5, "stun": 0.5, "desc": "Leap at the mouse and maul what you land on (short stun)."},
	"gut_rip": {"class": "claws", "tier": 3, "kind": "arc", "name": "Gut Rip", "cd": 9.0,
		"radius": 44.0, "angle": 50.0, "mult": 2.2, "execute": 1.6, "bleed": 5.0, "desc": "A deep tearing strike: much stronger against wounded enemies."},
	"feral_frenzy": {"class": "claws", "tier": 4, "kind": "multi_arc", "name": "Feral Frenzy", "cd": 14.0,
		"radius": 50.0, "angle": 120.0, "mult": 0.55, "hits": 7, "gap": 0.09, "bleed": 3.0, "drain": 0.15, "desc": "Seven wild slashes in front of you; heals you for 15% of the damage."},
	"cl_savage": {"class": "claws", "tier": 2, "kind": "passive", "name": "Savagery", "desc": "+12% attack speed with Bio-Claws."},
	"cl_bloodscent": {"class": "claws", "tier": 3, "kind": "passive", "name": "Blood Scent", "desc": "+20% damage with Bio-Claws against bleeding or poisoned enemies."},
	# ================================================================ ALIEN: PLASMA GLAIVE — reach, sweeping, burning
	"plasma_sweep": {"class": "glaive", "tier": 1, "kind": "arc", "name": "Plasma Sweep", "cd": 5.0,
		"radius": 72.0, "angle": 110.0, "mult": 1.2, "bleed": 2.0, "desc": "A wide burning sweep with the long blade."},
	"glaive_throw": {"class": "glaive", "tier": 2, "kind": "throw", "name": "Glaive Throw", "cd": 8.0,
		"speed": 400.0, "range": 240.0, "mult": 1.3, "style": "rock", "boomerang": true, "desc": "Throw the glaive: it cuts on the way out and back."},
	"impale": {"class": "glaive", "tier": 3, "kind": "line", "name": "Impale", "cd": 9.0,
		"length": 140.0, "width": 18.0, "mult": 1.9, "root": 1.0, "desc": "A long thrust that pins everything in a line for a moment."},
	"plasma_cyclone": {"class": "glaive", "tier": 4, "kind": "around", "name": "Plasma Cyclone", "cd": 13.0,
		"radius": 90.0, "mult": 2.4, "knock": 220.0, "bleed": 3.0, "desc": "Spin the glaive in a burning circle that throws enemies back."},
	"gl_reach": {"class": "glaive", "tier": 2, "kind": "passive", "name": "Long Arm", "desc": "+14 reach with a Plasma Glaive."},
	"gl_burn": {"class": "glaive", "tier": 3, "kind": "passive", "name": "Searing Edge", "desc": "Plasma Glaive basic attacks burn (damage over time)."},
	# ================================================================ ALIEN: PLASMA BLASTER — ranged energy weapon
	"charged_shot": {"class": "blaster", "tier": 1, "kind": "shot", "name": "Charged Shot", "cd": 4.5,
		"delay": 0.25, "mult": 1.8, "speed": 620.0, "range": 300.0, "style": "orb", "desc": "Charge a moment, then fire a heavy plasma bolt."},
	"scatter_blast": {"class": "blaster", "tier": 2, "kind": "shot", "name": "Scatter Blast", "cd": 7.0,
		"count": 5, "spread": 45.0, "mult": 0.6, "speed": 520.0, "range": 210.0, "style": "orb", "desc": "A close-range fan of five plasma pellets."},
	"overcharge_beam": {"class": "blaster", "tier": 3, "kind": "line", "name": "Overcharge Beam", "cd": 10.0,
		"length": 300.0, "width": 16.0, "mult": 2.0, "desc": "A searing beam that hits everything in a long line."},
	"plasma_grenade": {"class": "blaster", "tier": 4, "kind": "rain", "name": "Plasma Grenade", "cd": 12.0,
		"count": 1, "radius": 80.0, "mult": 3.0, "stun": 0.8, "range": 280.0, "desc": "Lob a grenade: a big plasma explosion that stuns."},
	"bl_rapid": {"class": "blaster", "tier": 2, "kind": "passive", "name": "Rapid Cycling", "desc": "+12% attack speed with a Plasma Blaster."},
	"bl_pierce": {"class": "blaster", "tier": 3, "kind": "passive", "name": "Piercing Plasma", "desc": "Plasma Blaster shots pass through enemies."},
	# ================================================================ ALIEN: PSI FOCUS — psionic power (the Grey's tool)
	"mind_spike": {"class": "psi", "tier": 1, "kind": "shot", "name": "Mind Spike", "cd": 4.0,
		"mult": 1.5, "stun": 0.3, "speed": 560.0, "range": 290.0, "style": "orb", "desc": "A spike of psychic force that briefly stuns."},
	"psi_wave": {"class": "psi", "tier": 2, "kind": "around", "name": "Psi Wave", "cd": 8.0,
		"radius": 84.0, "mult": 1.0, "knock": 260.0, "desc": "A wave of force around you that throws enemies away."},
	"psychic_crush": {"class": "psi", "tier": 3, "kind": "rain", "name": "Psychic Crush", "cd": 9.0,
		"count": 1, "radius": 56.0, "mult": 2.0, "slow": 2.0, "range": 300.0, "desc": "Crush everything in an area with your mind; they're slowed."},
	"phase_step": {"class": "psi", "tier": 4, "kind": "teleport", "name": "Phase Step", "cd": 10.0, "move": true,
		"distance": 170.0, "desc": "Teleport a short distance toward the mouse."},
	"ps_focus": {"class": "psi", "tier": 2, "kind": "passive", "name": "Focused Mind", "desc": "+15% skill damage with a Psi Focus."},
	"ps_shield": {"class": "psi", "tier": 3, "kind": "passive", "name": "Mind Over Matter", "desc": "+10% max health and 8% less damage taken with a Psi Focus."},
	# ================================================================ ALIEN: TENDRIL LASH — whips, grabs, toxins (the Cephalid's tool)
	"tendril_whip": {"class": "lash", "tier": 1, "kind": "line", "name": "Tendril Whip", "cd": 4.5,
		"length": 120.0, "width": 20.0, "mult": 1.3, "slow": 1.5, "desc": "Lash out with a long tendril that slows everything it hits."},
	"ink_spit": {"class": "lash", "tier": 2, "kind": "throw", "name": "Ink Spit", "cd": 7.0,
		"speed": 420.0, "range": 250.0, "mult": 0.9, "style": "web", "root": 1.5, "weaken": 4.0, "desc": "Spit sticky ink: roots the enemy and weakens its hits."},
	"constrict": {"class": "lash", "tier": 3, "kind": "arc", "name": "Constrict", "cd": 9.0,
		"radius": 60.0, "angle": 80.0, "mult": 1.6, "root": 1.8, "poison": 4.0, "desc": "Wrap and squeeze: roots and poisons."},
	"thousand_lashes": {"class": "lash", "tier": 4, "kind": "multi_arc", "name": "Thousand Lashes", "cd": 13.0,
		"radius": 80.0, "angle": 160.0, "mult": 0.5, "hits": 6, "gap": 0.1, "poison": 3.0, "desc": "Six lightning-fast lashes in a wide arc, poisoning."},
	"la_venom": {"class": "lash", "tier": 2, "kind": "passive", "name": "Venom Sacs", "desc": "Tendril Lash basic attacks poison."},
	"la_reach": {"class": "lash", "tier": 3, "kind": "passive", "name": "Long Tendrils", "desc": "+20 reach with a Tendril Lash."},
	# ================================================================ ALIEN: CARAPACE (off-hand) — living armor
	"harden": {"class": "carapace", "tier": 1, "kind": "stance", "name": "Harden", "cd": 7.0, "time": 2.5,
		"desc": "Harden your carapace for 2.5s: take 60% less damage."},
	"spike_burst": {"class": "carapace", "tier": 2, "kind": "around", "name": "Spike Burst", "cd": 9.0,
		"radius": 60.0, "mult": 1.0, "bleed": 4.0, "desc": "Spikes burst from your shell, cutting everything around you."},
	"shell_charge": {"class": "carapace", "tier": 3, "kind": "dash", "name": "Shell Charge", "cd": 10.0, "move": true,
		"distance": 140.0, "radius": 40.0, "mult": 1.3, "stun": 1.0, "desc": "Charge shell-first: stuns what you crash into."},
	"chitin_fortress": {"class": "carapace", "tier": 4, "kind": "stance", "name": "Chitin Fortress", "cd": 18.0, "time": 5.0,
		"desc": "For 5s take 50% less damage and reflect 30% of melee hits."},
	"ca_thick": {"class": "carapace", "tier": 2, "kind": "passive", "name": "Thick Shell", "desc": "+5 defense with a Carapace."},
	"ca_spines": {"class": "carapace", "tier": 3, "kind": "passive", "name": "Spined Shell", "desc": "With a Carapace, melee attackers take 15% of their hit back."},
	# ================================================================ ANDROID: MONO-BLADE — precise, quick, deadly
	"mono_slash": {"class": "blade", "tier": 1, "kind": "arc", "name": "Mono Slash", "cd": 4.0,
		"radius": 48.0, "angle": 70.0, "mult": 1.4, "desc": "A clean, wide cut with a monomolecular edge."},
	"dash_cut": {"class": "blade", "tier": 2, "kind": "dash", "name": "Dash Cut", "cd": 7.0, "move": true,
		"distance": 150.0, "radius": 36.0, "mult": 1.6, "desc": "Blur forward, cutting what you pass."},
	"precision_strike": {"class": "blade", "tier": 3, "kind": "arc", "name": "Precision Strike", "cd": 9.0,
		"radius": 44.0, "angle": 30.0, "mult": 2.4, "behind": 1.6, "desc": "A calculated strike: much stronger from behind."},
	"blade_storm": {"class": "blade", "tier": 4, "kind": "multi_arc", "name": "Blade Storm", "cd": 13.0,
		"radius": 58.0, "angle": 150.0, "mult": 0.55, "hits": 6, "gap": 0.08, "desc": "Six lightning-fast cuts in a wide arc."},
	"bd_edge": {"class": "blade", "tier": 2, "kind": "passive", "name": "Honed Edge", "desc": "+10% critical hit chance with a Mono-Blade."},
	"bd_swift": {"class": "blade", "tier": 3, "kind": "passive", "name": "Servo Wrists", "desc": "+12% attack speed with a Mono-Blade."},
	# ================================================================ ANDROID: POWER FIST — heavy hits, stuns, knockback
	"piston_punch": {"class": "fist", "tier": 1, "kind": "arc", "name": "Piston Punch", "cd": 4.5,
		"radius": 40.0, "angle": 50.0, "mult": 1.6, "knock": 240.0, "desc": "A hydraulic punch that sends enemies flying."},
	"ground_pound": {"class": "fist", "tier": 2, "kind": "around", "name": "Ground Pound", "cd": 8.0,
		"radius": 70.0, "mult": 1.3, "stun": 0.6, "desc": "Smash the ground: hurts and stuns everything around you."},
	"rocket_dash": {"class": "fist", "tier": 3, "kind": "dash", "name": "Rocket Dash", "cd": 9.0, "move": true,
		"distance": 140.0, "radius": 40.0, "mult": 1.8, "knock": 280.0, "stun": 0.8, "desc": "Rocket-boosted charge: smash and stun what you hit."},
	"seismic_slam": {"class": "fist", "tier": 4, "kind": "line", "name": "Seismic Slam", "cd": 12.0,
		"length": 170.0, "width": 30.0, "mult": 2.3, "stun": 1.0, "desc": "A shockwave that rips through the ground in a line."},
	"pf_heavy": {"class": "fist", "tier": 2, "kind": "passive", "name": "Heavy Knuckles", "desc": "Power Fist basic attacks knock enemies back."},
	"pf_armor": {"class": "fist", "tier": 3, "kind": "passive", "name": "Armored Arms", "desc": "+5 defense with a Power Fist."},
	# ================================================================ ANDROID: RAIL RIFLE — long range, piercing
	"rail_shot": {"class": "rifle", "tier": 1, "kind": "shot", "name": "Rail Shot", "cd": 5.0,
		"delay": 0.3, "mult": 2.0, "pierce": true, "speed": 820.0, "range": 380.0, "style": "arrow", "desc": "A hypersonic slug that pierces everything in a line."},
	"suppressing_fire": {"class": "rifle", "tier": 2, "kind": "shot", "name": "Suppressing Fire", "cd": 7.0,
		"count": 4, "gap": 0.1, "mult": 0.6, "slow": 1.0, "speed": 700.0, "range": 320.0, "style": "arrow", "desc": "Four quick shots that slow."},
	"concussive_round": {"class": "rifle", "tier": 3, "kind": "shot", "name": "Concussive Round", "cd": 9.0,
		"mult": 1.4, "stun": 1.2, "speed": 700.0, "range": 340.0, "style": "orb", "desc": "A heavy round that stuns."},
	"overcharged_rail": {"class": "rifle", "tier": 4, "kind": "shot", "name": "Overcharged Rail", "cd": 15.0,
		"delay": 0.8, "mult": 4.2, "pierce": true, "speed": 960.0, "range": 600.0, "style": "arrow", "desc": "Charge... then a devastating shot across the screen."},
	"rf_scope": {"class": "rifle", "tier": 2, "kind": "passive", "name": "Smart Scope", "desc": "+60 range with a Rail Rifle."},
	"rf_pierce": {"class": "rifle", "tier": 3, "kind": "passive", "name": "Penetrator Rounds", "desc": "Rail Rifle shots pass through enemies."},
	# ================================================================ ANDROID: PULSE SMG — fast, mobile
	"burst_fire": {"class": "smg", "tier": 1, "kind": "shot", "name": "Burst Fire", "cd": 4.0,
		"count": 5, "gap": 0.07, "mult": 0.42, "speed": 640.0, "range": 230.0, "style": "orb", "desc": "A quick five-round burst."},
	"pulse_spray": {"class": "smg", "tier": 2, "kind": "shot", "name": "Pulse Spray", "cd": 7.0,
		"count": 7, "spread": 50.0, "mult": 0.42, "speed": 600.0, "range": 210.0, "style": "orb", "desc": "Hose a cone of pulse rounds."},
	"rolling_burst": {"class": "smg", "tier": 3, "kind": "shot", "name": "Rolling Burst", "cd": 8.0, "move": true,
		"back": 110.0, "count": 3, "gap": 0.08, "mult": 0.7, "speed": 640.0, "range": 230.0, "style": "orb", "desc": "Roll away from the mouse and fire a burst at it."},
	"suppression_field": {"class": "smg", "tier": 4, "kind": "rain", "name": "Suppression Field", "cd": 12.0,
		"count": 12, "radius": 72.0, "time": 1.4, "mult": 0.45, "range": 260.0, "desc": "Saturate an area with fire for 1.4s."},
	"smg_rapid": {"class": "smg", "tier": 2, "kind": "passive", "name": "Hair Trigger", "desc": "+15% attack speed with a Pulse SMG."},
	"smg_mobile": {"class": "smg", "tier": 3, "kind": "passive", "name": "Light Frame", "desc": "+10% move speed with a Pulse SMG."},
	# ================================================================ ANDROID: ROCKET LAUNCHER — explosions
	"rocket": {"class": "launcher", "tier": 1, "kind": "shot", "name": "Rocket", "cd": 5.0,
		"mult": 1.5, "explode": 52.0, "speed": 420.0, "range": 300.0, "style": "orb", "desc": "A rocket that explodes on impact."},
	"cluster_rocket": {"class": "launcher", "tier": 2, "kind": "shot", "name": "Cluster Rockets", "cd": 8.0,
		"count": 3, "spread": 30.0, "mult": 0.8, "explode": 40.0, "speed": 400.0, "range": 280.0, "style": "orb", "desc": "Three rockets in a fan."},
	"napalm_strike": {"class": "launcher", "tier": 3, "kind": "rain", "name": "Napalm Strike", "cd": 10.0,
		"count": 1, "radius": 70.0, "mult": 1.6, "poison": 4.0, "range": 300.0, "desc": "A burning blast that sets the area's enemies alight."},
	"micro_missiles": {"class": "launcher", "tier": 4, "kind": "rain", "name": "Micro Missiles", "cd": 13.0,
		"count": 12, "radius": 90.0, "time": 1.0, "mult": 0.55, "range": 300.0, "desc": "A swarm of small missiles pounds an area."},
	"rl_blast": {"class": "launcher", "tier": 2, "kind": "passive", "name": "Bigger Warheads", "desc": "+20% skill damage with a Rocket Launcher."},
	"rl_reload": {"class": "launcher", "tier": 3, "kind": "passive", "name": "Autoloader", "desc": "Rocket Launcher skills recharge 15% faster."},
	# ================================================================ ANDROID: SHIELD GENERATOR (off-hand) — energy shields
	"energy_barrier": {"class": "shield_gen", "tier": 1, "kind": "stance", "name": "Energy Barrier", "cd": 7.0, "time": 2.5,
		"desc": "Project a barrier for 2.5s: take 60% less damage."},
	"pulse_wave": {"class": "shield_gen", "tier": 2, "kind": "around", "name": "Pulse Wave", "cd": 8.0,
		"radius": 72.0, "mult": 0.9, "knock": 260.0, "desc": "Discharge the shield: a wave that throws enemies away."},
	"overshield": {"class": "shield_gen", "tier": 3, "kind": "stance", "name": "Overshield", "cd": 16.0, "time": 6.0,
		"desc": "Gain a shield that absorbs 25% of your max health (6s)."},
	"deflector_dome": {"class": "shield_gen", "tier": 4, "kind": "stance", "name": "Deflector Dome", "cd": 18.0, "time": 4.0,
		"desc": "For 4s ranged attacks can't hurt you, and melee hits do 40% less."},
	"sg_cap": {"class": "shield_gen", "tier": 2, "kind": "passive", "name": "Capacitors", "desc": "+5 defense with a Shield Generator."},
	"sg_recharge": {"class": "shield_gen", "tier": 3, "kind": "passive", "name": "Fast Recharge", "desc": "Energy Barrier's cooldown is 30% shorter."},
	# ================================================================ HUMAN: BLASTER CARBINE — the trooper's rifle
	"blaster_burst": {"class": "carbine", "tier": 1, "kind": "shot", "name": "Blaster Burst", "cd": 4.0,
		"count": 3, "gap": 0.1, "mult": 0.65, "speed": 620.0, "range": 270.0, "style": "orb", "color": [1.0, 0.3, 0.25], "desc": "Three quick blaster bolts."},
	"stun_round": {"class": "carbine", "tier": 2, "kind": "shot", "name": "Stun Round", "cd": 8.0,
		"mult": 1.0, "stun": 1.2, "speed": 620.0, "range": 280.0, "style": "orb", "color": [0.4, 0.7, 1.0], "desc": "A blue stun bolt."},
	"piercing_bolt": {"class": "carbine", "tier": 3, "kind": "shot", "name": "Piercing Bolt", "cd": 9.0,
		"delay": 0.25, "mult": 1.9, "pierce": true, "speed": 760.0, "range": 340.0, "style": "orb", "color": [1.0, 0.3, 0.25], "desc": "A charged bolt that goes through everything."},
	"carbine_barrage": {"class": "carbine", "tier": 4, "kind": "rain", "name": "Carbine Barrage", "cd": 12.0,
		"count": 14, "radius": 70.0, "time": 1.2, "mult": 0.42, "range": 280.0, "color": [1.0, 0.3, 0.25], "desc": "Hammer an area with blaster fire."},
	"cb_steady": {"class": "carbine", "tier": 2, "kind": "passive", "name": "Steady Hands", "desc": "+10% attack speed with a Blaster Carbine."},
	"cb_crit": {"class": "carbine", "tier": 3, "kind": "passive", "name": "Marksman", "desc": "+8% critical hit chance with a Blaster Carbine."},
	# ================================================================ HUMAN: SHOTGUN — pellets everywhere
	"buckshot": {"class": "shotgun", "tier": 1, "kind": "shot", "name": "Buckshot", "cd": 4.5,
		"count": 7, "spread": 45.0, "mult": 0.42, "knock": 160.0, "speed": 620.0, "range": 170.0, "style": "orb", "color": [1.0, 0.85, 0.5],
		"desc": "A wide blast of seven pellets that pushes enemies back."},
	"slug": {"class": "shotgun", "tier": 2, "kind": "shot", "name": "Slug", "cd": 7.0,
		"mult": 2.3, "knock": 320.0, "speed": 700.0, "range": 230.0, "style": "orb", "color": [1.0, 0.85, 0.5], "desc": "One heavy slug that sends the target flying."},
	"dragon_breath": {"class": "shotgun", "tier": 3, "kind": "arc", "name": "Dragon's Breath", "cd": 9.0,
		"radius": 95.0, "angle": 45.0, "mult": 1.3, "poison": 4.0, "desc": "Incendiary shells: a burning cone of fire."},
	"double_barrel": {"class": "shotgun", "tier": 4, "kind": "shot", "name": "Double Barrel", "cd": 12.0,
		"count": 14, "spread": 60.0, "mult": 0.5, "knock": 240.0, "speed": 640.0, "range": 190.0, "style": "orb", "color": [1.0, 0.85, 0.5],
		"desc": "Both barrels at once: fourteen pellets."},
	"sg_choke": {"class": "shotgun", "tier": 2, "kind": "passive", "name": "Wide Choke", "desc": "Your Shotgun fires 2 more pellets."},
	"sg_knock": {"class": "shotgun", "tier": 3, "kind": "passive", "name": "Stopping Power", "desc": "Shotgun basic shots push enemies back."},
	# ================================================================ HUMAN: MINIGUN — spin it up
	"spin_up": {"class": "minigun", "tier": 1, "kind": "stance", "name": "Spin Up", "cd": 8.0, "time": 4.0,
		"desc": "Spin the barrels to full speed instantly, and +40% attack speed for 4s."},
	"bullet_hose": {"class": "minigun", "tier": 2, "kind": "shot", "name": "Bullet Hose", "cd": 7.0,
		"count": 12, "gap": 0.04, "mult": 0.3, "speed": 760.0, "range": 260.0, "style": "arrow", "desc": "A stream of twelve bullets."},
	"suppress": {"class": "minigun", "tier": 3, "kind": "shot", "name": "Suppress", "cd": 9.0,
		"count": 8, "spread": 35.0, "mult": 0.35, "slow": 1.5, "speed": 720.0, "range": 250.0, "style": "arrow", "desc": "Sweep the area: everything hit is slowed."},
	"lead_wall": {"class": "minigun", "tier": 4, "kind": "rain", "name": "Wall of Lead", "cd": 12.0,
		"count": 22, "radius": 80.0, "time": 1.5, "mult": 0.35, "range": 270.0, "desc": "Turn an area into a storm of bullets."},
	"mg_heavy": {"class": "minigun", "tier": 2, "kind": "passive", "name": "Braced Stance", "desc": "+4 defense with a Minigun."},
	"mg_spin": {"class": "minigun", "tier": 3, "kind": "passive", "name": "Greased Barrels", "desc": "Your Minigun spins up twice as fast."},
	# ================================================================ HUMAN: FLAMETHROWER — burn it all
	"flame_burst": {"class": "flamer", "tier": 1, "kind": "arc", "name": "Flame Burst", "cd": 4.5,
		"radius": 90.0, "angle": 40.0, "mult": 1.2, "poison": 3.0, "desc": "A big gout of fire that sets enemies alight."},
	"fire_wall": {"class": "flamer", "tier": 2, "kind": "line", "name": "Fire Line", "cd": 8.0,
		"length": 150.0, "width": 26.0, "mult": 1.0, "poison": 4.0, "desc": "A long jet of fire in a line."},
	"napalm_lob": {"class": "flamer", "tier": 3, "kind": "rain", "name": "Napalm Lob", "cd": 9.0,
		"count": 1, "radius": 66.0, "mult": 1.4, "poison": 5.0, "range": 260.0, "color": [1.0, 0.5, 0.15], "desc": "Lob a canister of napalm."},
	"inferno": {"class": "flamer", "tier": 4, "kind": "around", "name": "Inferno", "cd": 13.0,
		"radius": 100.0, "mult": 2.0, "poison": 5.0, "desc": "A ring of fire all around you."},
	"fl_hot": {"class": "flamer", "tier": 2, "kind": "passive", "name": "Hotter Fuel", "desc": "Your burns deal 30% more damage while you hold a Flamethrower."},
	"fl_proof": {"class": "flamer", "tier": 3, "kind": "passive", "name": "Fireproof Suit", "desc": "15% less damage taken while holding a Flamethrower."},
	# ================================================================ HUMAN: DRONE (engineer machine) — "kit" skills: the drone does them
	"drone_laser": {"class": "drone", "tier": 1, "kind": "kit", "name": "Drone Laser", "cd": 4.5,
		"length": 280.0, "width": 14.0, "mult": 1.6, "desc": "Your drone fires a piercing laser beam toward the mouse."},
	"drone_shield": {"class": "drone", "tier": 2, "kind": "kit", "name": "Shield Projector", "cd": 14.0,
		"desc": "Your drone projects a shield on you that absorbs 20% of your max health."},
	"missile_pods": {"class": "drone", "tier": 3, "kind": "kit", "name": "Missile Pods", "cd": 9.0,
		"mult": 1.0, "desc": "Your drone launches 4 missiles at the nearest enemies. Each explodes."},
	"drone_overload": {"class": "drone", "tier": 4, "kind": "kit", "name": "Overload", "cd": 14.0,
		"mult": 3.0, "desc": "Your drone dives at the mouse and explodes (it's rebuilt 3s later)."},
	"dr_optics": {"class": "drone", "tier": 2, "kind": "passive", "name": "Targeting Optics", "desc": "Your drone's shots deal 20% more damage."},
	"dr_twin": {"class": "drone", "tier": 3, "kind": "passive", "name": "Twin Drones", "desc": "A second drone flies with you and fires too (60% damage)."},
	# ================================================================ HUMAN: BATTLE ROBOT (engineer machine)
	"robot_smash": {"class": "robot", "tier": 1, "kind": "kit", "name": "Robot Smash", "cd": 5.0,
		"radius": 60.0, "mult": 1.5, "stun": 0.5, "desc": "Your robot leaps to the mouse and smashes the ground, stunning."},
	"robot_taunt": {"class": "robot", "tier": 2, "kind": "kit", "name": "Taunt Protocol", "cd": 12.0,
		"desc": "Your robot blares a siren: enemies nearby attack it instead of you for 5s, and it repairs 50% of its health."},
	"rocket_fists": {"class": "robot", "tier": 3, "kind": "kit", "name": "Rocket Fists", "cd": 9.0,
		"mult": 1.4, "desc": "Your robot launches both fists at the mouse. They explode."},
	"robot_overdrive": {"class": "robot", "tier": 4, "kind": "kit", "name": "Overdrive", "cd": 16.0,
		"desc": "Your robot grows, fully repairs and hits twice as hard for 8s."},
	"rb_armor": {"class": "robot", "tier": 2, "kind": "passive", "name": "Heavy Plating", "desc": "Your robot has 50% more health."},
	"rb_servos": {"class": "robot", "tier": 3, "kind": "passive", "name": "Fast Servos", "desc": "+15% attack speed with a Battle Robot."},
	# ================================================================ HUMAN: AIRCRAFT (engineer machine)
	"strafing_run": {"class": "aircraft", "tier": 1, "kind": "kit", "name": "Strafing Run", "cd": 5.0,
		"length": 300.0, "width": 30.0, "mult": 1.2, "desc": "Your aircraft dives and strafes a long line toward the mouse."},
	"carpet_bomb": {"class": "aircraft", "tier": 2, "kind": "rain", "name": "Carpet Bomb", "cd": 9.0,
		"count": 10, "radius": 90.0, "time": 1.2, "mult": 0.6, "range": 300.0, "desc": "Your aircraft carpet-bombs an area."},
	"napalm_drop": {"class": "aircraft", "tier": 3, "kind": "rain", "name": "Napalm Drop", "cd": 10.0,
		"count": 1, "radius": 72.0, "mult": 1.3, "poison": 5.0, "range": 300.0, "color": [1.0, 0.5, 0.15], "desc": "Your aircraft drops a napalm canister."},
	"airstrike": {"class": "aircraft", "tier": 4, "kind": "kit", "name": "Airstrike", "cd": 15.0,
		"mult": 4.0, "desc": "Your aircraft drops its heaviest bomb at the mouse: a huge explosion that stuns."},
	"ac_payload": {"class": "aircraft", "tier": 2, "kind": "passive", "name": "Bigger Payload", "desc": "+20% skill damage with an Aircraft."},
	"ac_wingman": {"class": "aircraft", "tier": 3, "kind": "passive", "name": "Wingman", "desc": "A second aircraft: every attack drops two bombs."},
	# ================================================================ HUMAN: RIOT SHIELD (off-hand)
	"riot_block": {"class": "riot_shield", "tier": 1, "kind": "stance", "name": "Riot Block", "cd": 7.0, "time": 2.5,
		"desc": "Plant the shield for 2.5s: take 60% less damage."},
	"riot_bash": {"class": "riot_shield", "tier": 2, "kind": "arc", "name": "Riot Bash", "cd": 8.0,
		"radius": 42.0, "angle": 60.0, "mult": 1.2, "stun": 0.8, "knock": 200.0, "desc": "Slam with the shield: stuns and pushes back."},
	"riot_charge": {"class": "riot_shield", "tier": 3, "kind": "dash", "name": "Riot Charge", "cd": 10.0, "move": true,
		"distance": 140.0, "radius": 40.0, "mult": 1.3, "stun": 1.0, "desc": "Charge behind the shield, stunning what you hit."},
	"phalanx": {"class": "riot_shield", "tier": 4, "kind": "stance", "name": "Phalanx", "cd": 18.0, "time": 5.0,
		"desc": "For 5s take 50% less damage and reflect 30% of melee hits."},
	"rs_heavy": {"class": "riot_shield", "tier": 2, "kind": "passive", "name": "Heavy Shield", "desc": "+5 defense with a Riot Shield."},
	"rs_cover": {"class": "riot_shield", "tier": 3, "kind": "passive", "name": "Cover", "desc": "Ranged attacks deal 25% less damage to you with a Riot Shield."},
	"mana_shield": {"class": "tome", "tier": 1, "kind": "barrier", "name": "Mana Shield", "cd": 12.0,
		"shield": 0.2, "desc": "A shield of mana absorbs damage worth 20% of your max health."},
	"mend": {"class": "tome", "tier": 2, "kind": "barrier", "name": "Mend", "cd": 14.0,
		"heal": 0.2, "desc": "Heal 20% of your max health."},
	"bind": {"class": "tome", "tier": 2, "kind": "shot", "name": "Bind", "cd": 9.0,
		"mult": 0.5, "root": 2.5, "style": "orb", "color": [0.6, 1.0, 0.65], "speed": 520.0, "range": 260.0, "desc": "Glowing chains root the first enemy hit for 2.5s."},
	"arcane_surge": {"class": "tome", "tier": 3, "kind": "stance", "name": "Arcane Surge", "cd": 20.0, "time": 6.0,
		"desc": "For 6s your skills recharge twice as fast and deal 15% more damage."},
	"mass_bind": {"class": "tome", "tier": 4, "kind": "around", "name": "Mass Bind", "cd": 16.0,
		"radius": 100.0, "mult": 0.6, "root": 2.0, "desc": "Chains burst out of the tome and root everything around you."},
	"tm_wisdom": {"class": "tome", "tier": 2, "kind": "passive", "name": "Wisdom", "desc": "+20 max health with a tome."},
	"tm_regen": {"class": "tome", "tier": 3, "kind": "passive", "name": "Meditation", "desc": "Skills recharge 10% faster with a tome."},
	"tm_scholar": {"class": "tome", "tier": 3, "kind": "passive", "name": "Scholar", "desc": "+10% skill damage with a tome."},
	"tm_quick": {"class": "tome", "tier": 4, "kind": "passive", "name": "Quick Study", "desc": "5% shorter cooldowns with a tome."},
}

# ---------------------------------------------------------------- upgrades
# Once every skill of a class is learned, each ACTIVE skill can be upgraded 3 times
# (1 weapon point per rank). Same skill, just better. Per rank:
const MAX_RANK := 3
const RANK_SCALE := {
	"mult": [0.15, "%+d%% damage"], "radius": [0.10, "%+d%% area"], "length": [0.12, "%+d%% length"],
	"width": [0.10, "%+d%% width"], "angle": [0.08, "%+d%% wider swing"], "distance": [0.15, "%+d%% distance"],
	"range": [0.15, "%+d%% range"], "speed": [0.10, "%+d%% projectile speed"], "time": [0.15, "%+d%% duration"],
	"stun": [0.15, "%+d%% stun"], "slow": [0.15, "%+d%% slow"], "bleed": [0.15, "%+d%% bleeding"], "knock": [0.15, "%+d%% knockback"],
	"cd": [-0.08, "%+d%% cooldown"],
	"shield": [0.15, "%+d%% shield"], "heal": [0.15, "%+d%% healing"], "root": [0.15, "%+d%% root"],
}


static func ranked(id: String, rank: int) -> Dictionary:
	## The skill's numbers at this upgrade rank.
	var d: Dictionary = DEFS[id].duplicate()
	if rank <= 0:
		return d
	for k in RANK_SCALE:
		if d.has(k) and (d[k] is float or d[k] is int):
			d[k] = float(d[k]) * (1.0 + float(RANK_SCALE[k][0]) * rank)
	if d.has("hits") and rank >= MAX_RANK:
		d.hits = int(d.hits) + 1
	if d.has("execute"):
		d.execute = float(d.execute) + 0.25 * rank
	if d.has("behind"):
		d.behind = float(d.behind) + 0.25 * rank
	return d


static func rank_text(id: String) -> String:
	## What one rank adds, e.g. "+15% damage, +10% area, -8% cooldown".
	var d: Dictionary = DEFS[id]
	var parts: Array[String] = []
	for k in RANK_SCALE:
		if d.has(k) and (d[k] is float or d[k] is int):
			parts.append(RANK_SCALE[k][1] % int(round(float(RANK_SCALE[k][0]) * 100.0)))
	if d.has("hits"):
		parts.append("+1 strike at rank 3")
	return ", ".join(parts)


const STARTERS := {"sword": "cleave", "spear": "thrust", "club": "smash", "axe": "chop", "dagger": "flurry", "shield": "block",
	"shortbow": "quickdraw", "longbow": "power_shot", "crossbow": "heavy_bolt", "sling": "skipping_stone", "knife": "slash", "quiver": "fire_arrow",
	"staff": "arcane_burst", "wand": "magic_missiles", "scepter": "arcane_slash", "ritual": "siphon", "runes": "explosive_rune", "tome": "mana_shield",
	"claws": "lacerate", "glaive": "plasma_sweep", "blaster": "charged_shot", "psi": "mind_spike", "lash": "tendril_whip", "carapace": "harden",
	"blade": "mono_slash", "fist": "piston_punch", "rifle": "rail_shot", "smg": "burst_fire", "launcher": "rocket", "shield_gen": "energy_barrier",
	"carbine": "blaster_burst", "shotgun": "buckshot", "minigun": "spin_up", "flamer": "flame_burst", "riot_shield": "riot_block",
	"drone": "drone_laser", "robot": "robot_smash", "aircraft": "strafing_run"}


static func xp_to_next(lvl: int) -> int:
	return int(40.0 * pow(lvl, 1.6))


static func of_class(cls: String) -> Array:
	var out := []
	for id in DEFS:
		if DEFS[id].class == cls:
			out.append(id)
	return out


# ================================================================ helpers
static func _enemies(team: String = "player") -> Array:
	## Everything a creature of this team can hit: monsters, and in a 1v1 the other player and their allies.
	var out := []
	for c in Game.world.get_tree().get_nodes_in_group("creatures"):
		if not c.dead and not c.disguised and c.team != team:
			out.append(c)
	return out


static func in_arc(origin: Vector2, dir: Vector2, radius: float, half_deg: float, team: String = "player") -> Array:
	var out := []
	for e in _enemies(team):
		var to: Vector2 = e.global_position - origin
		if to.length() <= radius + e.radius and (to.length() < 8.0 or absf(rad_to_deg(dir.angle_to(to))) <= half_deg):
			out.append(e)
	return out


static func in_circle(center: Vector2, r: float, team: String = "player") -> Array:
	return _enemies(team).filter(func(e): return center.distance_to(e.global_position) <= r + e.radius)


static func in_line(origin: Vector2, dir: Vector2, length: float, width: float, team: String = "player") -> Array:
	var out := []
	for e in _enemies(team):
		var to: Vector2 = e.global_position - origin
		var along := to.dot(dir)
		var side := absf(to.dot(dir.orthogonal()))
		if along >= -8.0 and along <= length + e.radius and side <= width * 0.5 + e.radius:
			out.append(e)
	return out


# Skill hits on the other PLAYER (PvE is unchanged), on top of Player.PVP_DAMAGE_MULT: the weapon
# classes listed here deal this much (knight melee: closing the gap was a one-shot combo).
const PVP_SKILL_MULT := {"sword": 0.935, "spear": 0.935, "club": 0.935, "axe": 0.935, "dagger": 0.935, "shield": 0.935}
const MELEE_KINDS := ["arc", "multi_arc", "dash", "around", "launch", "blink", "line"]   # count as melee hits on players


static func hit(p: Player, e: Creature, mult: float, d: Dictionary, skill: bool = true) -> void:
	var prev := CombatLog.push(String(d.get("name", CombatLog.source if CombatLog.source != "" else ("Skill" if skill else "Basic attack"))), p)
	_hit(p, e, mult, d, skill)
	CombatLog.pop(prev)


static func _hit(p: Player, e: Creature, mult: float, d: Dictionary, skill: bool = true) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	var dmg := p.attack_damage() * mult * p.skill_mult(skill) * p.situational_mult(e)
	if p.kit != null:
		dmg *= p.kit.class_mult(String(d.get("class", "")), skill)
	if d.has("execute") and e.hp < e.max_hp * 0.3:
		dmg *= float(d.execute)
	if d.has("behind") and p.is_behind(e):
		dmg *= float(d.behind)
		Game.float_text(e.global_position + Vector2(0, -44), "Backstab!", Color(1, 0.6, 0.3))
	if skill and e is Player and e != p:
		dmg = pvp_skill_damage(dmg, String(d.get("class", "")))
	if d.get("pierce_armor", false):   # ignores all armor (players' defense, monsters' armor / shields)
		e.status["pierced"] = 1.0
	# on a player, a melee skill is a melee hit (Parry / Brace / thorns answer it); monsters are unchanged
	e.take_damage(dmg, p, not skill or (e is Player and String(d.get("kind", "")) in MELEE_KINDS))
	if is_instance_valid(e):
		e.status.erase("pierced")
	p.on_dealt_damage(e, dmg, String(d.get("class", "")))
	if d.has("drain"):
		p.heal_quiet(dmg * float(d.drain))
	if e.dead:
		return
	if d.has("weaken"):
		e.add_status("weaken", float(d.weaken))
	if skill and p.kit != null:
		p.kit.on_skill_hit(e, d)
		if not is_instance_valid(e) or e.dead:
			return
	if d.has("stun"):
		e.add_status("stun", float(d.stun))
	if d.has("slow"):
		e.add_status("slow", float(d.slow) * (1.3 if d.get("class", "") == "quiver" and p.skills_owned.has("qv_potent") else 1.0))
	var potent := 1.3 if d.get("class", "") == "quiver" and p.skills_owned.has("qv_potent") else 1.0
	if d.has("bleed"):
		e.poison(p.attack_damage() * 0.25 + 1.0, float(d.bleed) * potent)
	if d.has("poison"):
		e.poison(p.attack_damage() * 0.45 + 2.0, float(d.poison) * potent)
	if d.has("root"):
		e.add_status("root", float(d.root) * potent)
	if d.has("sunder"):
		e.add_status("sunder", float(d.sunder) * potent)
	if d.has("knock"):
		var away: Vector2 = (e.global_position - p.global_position).normalized()
		e.force_move(away * float(d.knock), 0.18)


static func pvp_skill_damage(dmg: float, cls: String) -> float:
	## A skill hit from the other player: scaled by the weapon class's PvP factor.
	return dmg * float(PVP_SKILL_MULT.get(cls, 1.0))


# ================================================================ execute an active
static func execute(p: Player, id: String, aim: Vector2) -> bool:
	var prev := CombatLog.push(String(DEFS[id].name) if DEFS.has(id) else id, p)
	var ok := _execute(p, id, aim)
	CombatLog.pop(prev)
	return ok


static func _execute(p: Player, id: String, aim: Vector2) -> bool:
	var d: Dictionary = ranked(id, p.skill_rank(id))
	d["class"] = DEFS[id].class
	if p.kit != null:
		d = p.kit.adjust_skill(id, d)
	var col: Color = CLASS_COLORS[d.class]
	if d.has("hp_cost"):   # blood magic: pay with health
		var hc := p.max_hp * float(d.hp_cost)
		if p.hp <= hc + 1.0:
			p.msg("Too weak to pay %d health." % int(hc), Color(0.9, 0.4, 0.4))
			return false
		p.hp -= hc
		Game.float_text(p.global_position + Vector2(0, -40), "-%d" % int(hc), Color(0.9, 0.2, 0.25))
	var dir := (aim - p.global_position).normalized()
	if dir == Vector2.ZERO:
		dir = p.facing
	p.face_toward(p.global_position + dir)
	match d.kind:
		"arc":
			var r := float(d.radius) * (1.4 if id == "wall_breaker" and p.has_skill("club_demolish") else 1.0)
			Effect.arc(p.global_position, dir, r, float(d.angle), col)
			for e in in_arc(p.global_position, dir, r, float(d.angle), p.team):
				hit(p, e, float(d.mult), d)
			hit_structures(p, p.global_position + dir * r * 0.5, r * 0.5, float(d.mult))
			if d.get("breaker", false):
				_break_built(p, dir, r)
			if d.get("fell", false):
				_fell_trees(p, dir, r)
		"multi_arc":
			for k in int(d.hits):
				if k == 0:
					_arc_strike(p, d, dir, col, false)
				else:
					p.get_tree().create_timer(float(d.gap) * k).timeout.connect(Skills._arc_strike.bind(p, d, dir, col, true))
		"line":
			Effect.lane(p.global_position, dir, float(d.length), float(d.width), col)
			for e in in_line(p.global_position, dir, float(d.length), float(d.width), p.team):
				hit(p, e, float(d.mult), d)
		"around":
			Effect.ring(p.global_position, col, float(d.radius), 0.35)
			for e in in_circle(p.global_position, float(d.radius), p.team):
				hit(p, e, float(d.mult), d)
			hit_structures(p, p.global_position, float(d.radius), float(d.mult))
		"dash":
			if not p.can_move():
				return false
			var dur := 0.16 if float(d.distance) < 150.0 else 0.28
			var start := p.global_position
			p.force_move(dir * float(d.distance) / dur, dur)
			Effect.ring(p.global_position, col, 14.0, 0.25)
			p.get_tree().create_timer(dur).timeout.connect(Skills._dash_land.bind(p, d, dir, col, start))
		"blink":
			var best: Creature = null
			var bd := float(d.range)
			for e in _enemies(p.team):
				var dist := aim.distance_to(e.global_position)
				if dist < 80.0 and p.global_position.distance_to(e.global_position) < bd:
					bd = p.global_position.distance_to(e.global_position)
					best = e
			if best == null:
				Game.message("No target near the mouse.", Color(1, 0.7, 0.5))
				return false
			var behind: Vector2 = best.global_position - best.facing.normalized() * (best.radius + 16.0)
			if not Game.world.is_walkable_static(Game.world.world_to_cell(behind)):
				behind = best.global_position + (best.global_position - p.global_position).normalized() * (best.radius + 16.0)
			Effect.burst(p.global_position, Color(0.3, 0.3, 0.4), 16.0)
			p.global_position = behind
			p.stop()
			p.face_toward(best.global_position)
			Effect.burst(behind, Color(0.3, 0.3, 0.4), 16.0)
			hit(p, best, float(d.mult), d.merged({"behind": 1.5}))
		"throw":
			var pr := Projectile.new()
			pr.team = p.team
			pr.owner_creature = p
			pr.style = d.get("style", "arrow")
			pr.position = p.global_position + Vector2(0, -8) + dir * 10.0
			pr.vel = dir * float(d.speed)
			pr.max_range = float(d.range)
			pr.damage = p.attack_damage() * float(d.mult) * p.skill_mult(true)
			pr.hit_radius = 6.0
			pr.color = col
			pr.boomerang = d.get("boomerang", false)
			pr.weapon_class = d.class
			pr.skill_shot = true
			pr.source_name = String(d.name)
			if id == "javelin" and p.has_skill("spear_pin"):
				pr.effect = {"root": 1.5}
			if id == "throwing_knife" and p._coat_poison_t > 0.0:
				pr.poison = true
			Game.world.overlay.add_child(pr)
		"vault":
			if not p.can_move():
				return false
			var dist := minf(float(d.distance), aim.distance_to(p.global_position))
			var land := p.global_position + dir * maxf(dist, 50.0)
			var tries := 0
			while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 8:
				land -= dir * 10.0
				tries += 1
			if not Game.world.is_walkable_static(Game.world.world_to_cell(land)):
				Game.message("Nowhere to land.", Color(1, 0.7, 0.5))
				return false
			p.vault_to(land)
		"stance":
			p.start_stance(id, float(d.time))
		"kit":   # done by the class kit (e.g. the engineer's machines act from where they are)
			return p.kit != null and p.kit.kit_skill(id, d, aim)
		"teleport":
			var w := Game.world
			var land := p.global_position + dir * minf(float(d.distance), maxf(40.0, aim.distance_to(p.global_position)))
			var tries := 0
			while not w.is_walkable_static(w.world_to_cell(land)) and tries < 12:
				land -= dir * 12.0
				tries += 1
			if not w.is_walkable_static(w.world_to_cell(land)) or land.distance_to(p.global_position) < 20.0:
				p.msg("Nowhere to blink.", Color(1, 0.7, 0.5))
				return false
			Effect.burst(p.global_position, col, 18.0)
			p.global_position = land
			p._last_cell = p.cell()
			p.stop()
			Effect.burst(land, col, 18.0)
		"barrier":
			if d.has("shield"):
				p.barrier = maxf(p.barrier, p.max_hp * float(d.shield))
				Game.float_text(p.global_position + Vector2(0, -44), "+%d shield" % int(p.max_hp * float(d.shield)), col)
			if d.has("heal"):
				p.heal(p.max_hp * float(d.heal))
			Effect.ring(p.global_position, col, 26.0, 0.45)
			if d.has("slow_around"):
				Effect.ring(p.global_position, col, float(d.slow_around), 0.4)
				for e in in_circle(p.global_position, float(d.slow_around), p.team):
					e.add_status("slow", 3.0)
		"rune_trap":
			return MageKit.place_rune(p, p.global_position + (aim - p.global_position).limit_length(float(d.range)), d)
		"shot":
			return _shot(p, id, d, dir, aim, col)
		"rain":
			_rain(p, d, aim, col)
		"kickback":
			if not p.can_move():
				return false
			Effect.arc(p.global_position, dir, float(d.radius), float(d.angle), col)
			for e in in_arc(p.global_position, dir, float(d.radius), float(d.angle), p.team):
				hit(p, e, float(d.mult), d)
			var land := p.global_position - dir * float(d.distance)
			var tries := 0
			while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 8:
				land += dir * 12.0
				tries += 1
			p.vault_to(land)
		"launch":
			var targets := in_arc(p.global_position, dir, float(d.radius), 50.0, p.team)
			if targets.is_empty():
				Effect.arc(p.global_position, dir, float(d.radius), 50.0, col)
				return true
			targets.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
			var t: Creature = targets[0]
			hit(p, t, float(d.mult), d)
			if is_instance_valid(t) and not t.dead:
				if t is Enemy:
					t.launched_t = 0.35
				else:
					t.force_move(dir * float(d.get("knock", 300.0)), 0.25)
	return true


static func _arc_strike(p: Player, d: Dictionary, dir: Vector2, col: Color, reaim: bool) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var dd := (p.aim_pos() - p.global_position).normalized() if reaim else dir
	Effect.arc(p.global_position, dd, float(d.radius), float(d.angle), col)
	for e in in_arc(p.global_position, dd, float(d.radius), float(d.angle), p.team):
		hit(p, e, float(d.mult), d)


static func _dash_land(p: Player, d: Dictionary, dir: Vector2, col: Color, start: Vector2 = Vector2.INF) -> void:
	## Hits everything along the dash, not just where you end up (so dashing at someone close can't overshoot them).
	if not is_instance_valid(p) or p.dead:
		return
	Effect.ring(p.global_position, col, float(d.radius), 0.25)
	var hit_list := in_circle(p.global_position + dir * 10.0, float(d.radius), p.team)
	if start != Vector2.INF:
		for e in in_line(start, dir, start.distance_to(p.global_position) + 10.0, float(d.radius) * 1.6, p.team):
			if not e in hit_list:
				hit_list.append(e)
	for e in hit_list:
		hit(p, e, float(d.mult), d)


# Skills are made for fighting creatures: against buildings they only do a share of their damage
# (so a raid is won with siege tools, bombs and steady hits, not by spamming area spells at walls).
const SKILL_STRUCT_MULT := 0.35
const WALL_BREAKER_MULT := 3.5   # Wall Breaker is the siege skill, so it keeps more (was 6x)


static func _break_built(p: Player, dir: Vector2, r: float) -> void:
	## Wall Breaker: big damage to enemy buildings in front of you.
	var w := Game.world
	for c in w.structures_in(p.global_position + dir * r * 0.6, r * 0.6, p.team):
		w.damage_structure(c, p.attack_damage() * WALL_BREAKER_MULT, p)


static func hit_structures(p: Player, center: Vector2, r: float, mult: float) -> void:
	## Area skills and explosions also hurt enemy buildings, but much less than creatures (clubs hit them harder).
	var w := Game.world
	var k := 1.5 if p.weapon_class() == "club" else 1.0
	for c in w.structures_in(center, r, p.team):
		w.damage_structure(c, p.attack_damage() * mult * k * SKILL_STRUCT_MULT, p)


static func _fell_trees(p: Player, dir: Vector2, r: float) -> void:
	var w := Game.world
	var center := w.world_to_cell(p.global_position + dir * r * 0.5)
	for y in range(center.y - 1, center.y + 2):
		for x in range(center.x - 1, center.x + 2):
			var c := Vector2i(x, y)
			var od := Defs.obj(w.get_object(c))
			if od.get("harvest", {}).get("tool", "") == "axe" and not od.get("nest", false):
				for g in w.harvest(c):
					p.give_item(g[0], g[1])



# ================================================================ archer shots
# No lambdas here: delayed shots use bound static functions, and projectiles carry their
# skill data (Projectile.shot) and call back into shot_hit / shot_impact.
static func _shot(p: Player, id: String, d: Dictionary, dir: Vector2, aim: Vector2, col: Color) -> bool:
	if d.get("back", 0.0) > 0.0:   # roll away first
		if not p.can_move():
			return false
		var land := p.global_position - dir * float(d.back)
		var tries := 0
		while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 8:
			land += dir * 12.0
			tries += 1
		p.vault_to(land)
	if d.has("color"):
		col = Color(d.color[0], d.color[1], d.color[2])
	var delay := float(d.get("delay", 0.0)) + (0.36 if d.get("back", 0.0) > 0.0 else 0.0)
	var count := int(d.get("count", 1))
	var gap := float(d.get("gap", 0.0))
	var spread := deg_to_rad(float(d.get("spread", 0.0)))
	if delay > 0.0:
		Effect.lane(p.global_position, dir, float(d.range), 6.0, Color(col, 0.6))
	for k in count:
		var t := delay + gap * k
		var ang := 0.0
		if spread > 0.0 and count > 1:
			ang = -spread * 0.5 + spread * float(k) / (count - 1)
		var reaim := gap > 0.0 or delay > 0.0
		if t <= 0.0:
			_fire_later(p, d, dir, aim, ang, col, reaim)
		else:
			p.get_tree().create_timer(t).timeout.connect(Skills._fire_later.bind(p, d, dir, aim, ang, col, reaim))
	return true


static func _fire_later(p: Player, d: Dictionary, dir: Vector2, aim: Vector2, ang: float, col: Color, reaim: bool) -> void:
	if not is_instance_valid(p) or p.dead:
		return
	var dd := (aim - p.global_position).normalized() if reaim else dir
	if dd == Vector2.ZERO:
		dd = dir
	fire_shot(p, d, dd.rotated(ang), col, p.global_position, int(d.get("bounce", 0)), [])


static func fire_shot(p: Player, d: Dictionary, dir: Vector2, col: Color, from: Vector2, bounces: int, skip: Array) -> Projectile:
	var pr := Projectile.new()
	pr.team = p.team
	pr.owner_creature = p
	pr.style = d.get("style", "arrow")
	pr.position = from + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * float(d.get("speed", 520.0)) * p.arrow_speed_mult()
	pr.max_range = float(d.get("range", 260.0)) * p.arrow_speed_mult()
	pr.damage = 0.0
	pr.hit_radius = float(d.get("hit_r", 6.0 if pr.style == "rock" else 5.0))
	pr.color = col
	pr.pierce = d.get("pierce", false)
	pr.weapon_class = d.class
	pr.shot = d
	pr.shot_bounces = bounces
	pr.shot_skip = skip
	for e in skip:
		pr._hit_list.append(e)
	Game.world.overlay.add_child(pr)
	return pr


static func shot_hit(pr: Projectile, e: Creature) -> void:
	if not is_instance_valid(pr.owner_creature):
		return
	var p := pr.owner_creature as Player
	var d: Dictionary = pr.shot
	if p == null or not is_instance_valid(p) or not e is Creature or e.team == p.team:
		return
	var at := e.global_position
	if d.has("explode"):
		_explode(p, d, at, pr.color)
	else:
		hit(p, e, float(d.mult), d)
	if d.get("pull", false):
		_pull_to(p, at)
	if pr.shot_bounces > 0:
		var nxt: Creature = null
		var bd := 170.0
		for o in _enemies(p.team):
			if o == e or o in pr.shot_skip:
				continue
			var dist: float = o.global_position.distance_to(at)
			if dist < bd:
				bd = dist
				nxt = o
		if nxt != null:
			var sk: Array = pr.shot_skip.duplicate()
			if is_instance_valid(e):
				sk.append(e)
			fire_shot(p, d, (nxt.global_position - at).normalized(), pr.color, at + Vector2(0, 8), pr.shot_bounces - 1, sk)


static func shot_impact(pr: Projectile, at: Vector2) -> void:
	if not is_instance_valid(pr.owner_creature):   # the shooter is gone (left the game) while it flew
		return
	var p := pr.owner_creature as Player
	var d: Dictionary = pr.shot
	if p == null:
		return
	if d.has("explode"):
		_explode(p, d, at, pr.color)
	if d.get("pull", false):
		_pull_to(p, at)


static func _explode(p: Player, d: Dictionary, at: Vector2, col: Color) -> void:
	var r := float(d.explode)
	Effect.burst(at, col, r)
	for e in in_circle(at, r, p.team):
		hit(p, e, float(d.mult), d)
	hit_structures(p, at, r, float(d.mult))


static func _pull_to(p: Player, at: Vector2) -> void:
	var dir := (at - p.global_position).normalized()
	var land := at - dir * 22.0
	if land.distance_to(p.global_position) < 30.0:
		return
	var tries := 0
	while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 10:
		land -= dir * 12.0
		tries += 1
	p.collision_mask = 0
	p._vault_t = 0.25
	p._vault_len = 0.25
	p.force_move((land - p.global_position) / 0.25, 0.25)


static func _rain(p: Player, d: Dictionary, aim: Vector2, col: Color) -> void:
	if d.has("color"):
		col = Color(d.color[0], d.color[1], d.color[2])
	var at := p.global_position + (aim - p.global_position).limit_length(float(d.range))
	var r := float(d.radius)
	var count := int(d.count)
	Effect.telegraph(at, col, r, 0.5)
	if count <= 1:
		p.get_tree().create_timer(0.55).timeout.connect(Skills._rain_drop.bind(p, d, at, r, col, true))
		return
	var dur := float(d.get("time", 1.0))
	for k in count:
		var spot := at + Vector2.from_angle(randf() * TAU) * randf() * r
		p.get_tree().create_timer(0.5 + dur * float(k) / count).timeout.connect(Skills._rain_drop.bind(p, d, spot, 26.0, col, false))


static func _rain_drop(p: Player, d: Dictionary, at: Vector2, r: float, col: Color, big: bool) -> void:
	if not is_instance_valid(p):
		return
	Effect.burst(at, Color(0.7, 0.6, 0.5) if big else col, r if big else 16.0)
	for e in in_circle(at, r, p.team):
		hit(p, e, float(d.mult), d)
	hit_structures(p, at, r, float(d.mult))
