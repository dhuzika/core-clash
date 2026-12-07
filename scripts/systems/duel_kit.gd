class_name DuelKit
## Arena builds: a character at the early-game battle cap with everything maxed.
## Used by Arena vs Bot (ArenaMode) and by the PvP balance lab (scripts/tests/duel_sim.gd).
##
## A build is a Dictionary: {char, order, main, off, element}
##   char     knight / archer / mage (medieval), alien / android / human (sci-fi)
##   order    the sub-class (all 30 points go there: its 25-point ultimate + the 30-point milestone)
##   main     the weapon class in the main hand
##   off      the class's off-hand (shield / quiver / tome / carapace / shield_gen / riot_shield) or ""
##   element  Elemental Mage only: fire / water / air ("" = random)
## Everything else is the same for everyone: level 30, every weapon tree of the class at level 25
## (all skills learned and fully upgraded), the best common weapon of its class, iron armor, boots and two rings.

const MEDIEVAL_CHARS := ["knight", "archer", "mage"]
const CHARS := ["knight", "archer", "mage", "alien", "android", "human"]
const CHAR_NAMES := {"knight": "Knight", "archer": "Archer", "mage": "Mage", "alien": "Alien", "android": "Android", "human": "Human"}
const MAINS := {"knight": ["sword", "spear", "club", "axe", "dagger"],
	"archer": ["shortbow", "longbow", "crossbow", "sling", "knife"],
	"mage": ["staff", "wand", "scepter", "ritual", "runes"],
	"alien": ["claws", "glaive", "blaster", "psi", "lash"],
	"android": ["blade", "fist", "rifle", "smg", "launcher"],
	"human": ["carbine", "shotgun", "minigun", "flamer", "drone", "robot", "aircraft"]}
const ORDERS_OF := {"knight": ["bastion", "blood", "constellation"], "archer": ["sylph", "outrider", "trickster"],
	"mage": ["necromancer", "elemental", "chronomancer"], "alien": ["reptilian", "grey", "cephalid"],
	"android": ["juggernaut", "infiltrator", "exterminator"], "human": ["engineer", "trooper", "soldier"]}
const OFFHAND := {"knight": "shield", "archer": "quiver", "mage": "tome", "alien": "carapace", "android": "shield_gen", "human": "riot_shield"}
# mid-tier off-hands (the sci-fi ones match the Iron Shield: 3 armor + 10 health vs 4 armor)
const OFFHAND_ITEM := {"shield": "iron_shield", "quiver": "feather_quiver", "tome": "jungle_codex",
	"carapace": "synth_shell", "shield_gen": "shield_emitter", "riot_shield": "legion_shield"}
const ARMOR := "iron_armor"
# boots and two rings for everyone, from the class's own world, as close in stats as the two worlds allow
const BOOTS := {"medieval": "lizard_boots", "scifi": "thruster_boots"}          # +12% speed +4% dodge / +14% speed
const RINGS := {"medieval": ["ice_crystal_ring", "jade_ring"],                  # 6% shorter cooldowns, +5% damage
	"scifi": ["circuit_ring", "targeting_chip"]}                                 # 5% shorter cooldowns, +5% damage +3% dodge
const LEVEL := 30
const ORDER_POINTS := 30
const WEAPON_LEVEL := 25
const NECRO_SOULS := 90   # 3 raises (20 + 30 + 40: each undead makes the next cost 10 more)
const NECRO_KILLS := ["werewolf", "black_bear", "dire_wolf"]
const AMMO := ["fire_arrows", "poison_arrows", "frost_arrows", "net_arrows", "tracer_arrows"]
const POTIONS := [["lesser_heal_potion", 25], ["greater_heal_potion", 2], ["unicorn_elixir", 2]]   # every arena / raid fighter
const RESET_TIMERS := ["_heal_cd", "_attack_cd", "_coat_poison_t", "_rage_t", "_invuln_t", "_fortress_t", "_fortress_cd", "_frenzy_t",
	"_frenzy_cd", "_unbreak_cd", "_bloodlet_t", "_avatar_t", "_citadel_t", "_hunt_t", "_starbound_t", "_ult_cd"]

static var _weapons := {}


static func offhand_allowed(char_class: String, main: String) -> bool:
	## Every spear and every staff is two-handed; so are the sci-fi weapons with no one-handed version
	## (glaive, rifle, launcher, shotgun, minigun, flamethrower).
	if (char_class == "knight" and main == "spear") or (char_class == "mage" and main == "staff"):
		return false
	return weapon_item(main, true) != ""


static func all_builds(chars: Array = MEDIEVAL_CHARS) -> Array:
	## The builds the balance lab plays: knights with and without a shield, archers with a quiver,
	## mages with a tome (staff: none). Medieval only unless `chars` says otherwise.
	var out := []
	for c in chars:
		for o in ORDERS_OF[c]:
			for m in MAINS[c]:
				var allowed := offhand_allowed(c, m)
				if c == "knight":
					out.append({"char": c, "order": o, "main": m, "off": ""})
					if allowed:
						out.append({"char": c, "order": o, "main": m, "off": "shield"})
				else:
					out.append({"char": c, "order": o, "main": m, "off": OFFHAND[c] if allowed else ""})
	return out


static func weapon_item(main: String, one_hand: bool) -> String:
	## The best COMMON weapon of a class (no dungeon-only or rare drops), by damage per second.
	## "" if there is none (e.g. no one-handed glaive).
	var key := "%s|%s" % [main, one_hand]
	if _weapons.has(key):
		return _weapons[key]
	var best := ""
	var best_dps := -1.0
	for id in Items.defs:
		var d: Dictionary = Items.defs[id]
		if not d.get("weapon", false) or String(d.get("class", "")) != main or d.get("dungeon", false) \
				or d.has("rarity") or (d.get("world", "") == "scifi") != (main in Skills.SCIFI_CLASSES):
			continue
		if one_hand and d.get("two_handed", false):
			continue
		var dps := float(d.get("damage", 1)) / float(d.get("attack_speed", 1.0))
		if dps > best_dps + 0.001 or (absf(dps - best_dps) <= 0.001 and d.size() < Items.defs[best].size()):
			best = id
			best_dps = dps
	_weapons[key] = best
	return best


static func skill_pool(b: Dictionary) -> Array:
	## The actives this build can put on Q / W / E: its main weapon's, then its off-hand's.
	var pool := []
	for cls in [String(b.main), String(b.off)]:
		if cls == "" or (cls == "quiver" and b.main == "knife"):   # special arrows need a bow, crossbow or sling
			continue
		for id in Skills.of_class(cls):
			if Skills.DEFS[id].kind != "passive":
				pool.append(id)
	return pool


static func random_loadout(b: Dictionary, rng: RandomNumberGenerator) -> Array[String]:
	var pool := skill_pool(b)
	for i in range(pool.size() - 1, 0, -1):   # shuffle with our own rng (repeatable runs)
		var j := rng.randi() % (i + 1)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return _three(pool)


static func default_loadout(b: Dictionary) -> Array[String]:
	return _three(skill_pool(b))


static func _three(pool: Array) -> Array[String]:
	var lo: Array[String] = []
	for id in pool.slice(0, 3):
		lo.append(String(id))
	while lo.size() < 3:
		lo.append("")
	lo.append("")
	return lo


static func describe(b: Dictionary) -> String:
	var s := "%s · %s" % [Orders.ORDERS[b.order].name, Skills.CLASS_NAMES[b.main]]
	if String(b.off) != "":
		s += " + " + Skills.CLASS_NAMES[b.off]
	if b.order == "elemental" and String(b.get("element", "")) != "":
		s += " (" + String(b.element) + ")"
	return s


static func apply(p: Player, b: Dictionary, loadout: Array = [], rng: RandomNumberGenerator = null) -> void:
	## Turn this player into the build: class, sub-class, maxed skills, gear, full health,
	## every cooldown and timer reset. Q/W/E: `loadout` if it fits the build, else random (with `rng`),
	## else the first three of the build's skills.
	for i in p.inventory.slots.size():
		p.inventory.slots[i] = null
	p.become_class(String(b.char), String(b.main))
	for i in Player.BAG:   # become_class hands out starting items: an arena fighter has only its build
		p.inventory.slots[i] = null
	p.level = LEVEL
	p.xp = 0
	for cls in Skills.classes_for(String(b.char)):
		p.weapon_level[cls] = WEAPON_LEVEL
		for id in Skills.of_class(cls):
			p.skills_owned[id] = true
			if Skills.DEFS[id].kind != "passive":
				p.skill_ranks[id] = Skills.MAX_RANK
	p.orders[String(b.order)] = ORDER_POINTS
	var off := String(b.off) if offhand_allowed(String(b.char), String(b.main)) else ""
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon_item(String(b.main), off != ""), "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": OFFHAND_ITEM[off], "count": 1} if off != "" else null
	p.inventory.slots[Player.SLOT_ARMOR] = {"id": ARMOR, "count": 1}
	var wk := String(Player.CLASS_WORLD.get(String(b.char), "medieval"))
	p.inventory.slots[Player.SLOT_BOOTS] = {"id": BOOTS[wk], "count": 1}
	p.inventory.slots[Player.SLOT_RING1] = {"id": RINGS[wk][0], "count": 1}
	p.inventory.slots[Player.SLOT_RING2] = {"id": RINGS[wk][1], "count": 1}
	for pot in POTIONS:
		p.inventory.add(String(pot[0]), int(pot[1]))
	if b.char == "archer":
		for am in AMMO:
			p.inventory.add(am, 99)
	if b.order == "elemental":
		var el := String(b.get("element", ""))
		if not el in Orders.ELEMENTS:
			el = Orders.ELEMENTS[(rng.randi() if rng != null else randi()) % Orders.ELEMENTS.size()]
		p.choose_element(el)
	if b.order == "necromancer":
		_necro_prep(p)
	var lo: Array[String] = []
	var pool := skill_pool(b)
	for id in loadout.slice(0, 3):
		if String(id) == "" or String(id) in pool:
			lo.append(String(id))
	if lo.size() == 3:
		lo.append("")
	else:
		lo = random_loadout(b, rng) if rng != null else default_loadout(b)
	p.loadout = lo
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	for t in RESET_TIMERS:
		p.set(t, 0.0)
	p._avatar_active = false
	p._blood_debt = 0
	p.status = {}
	p._poison_t = 0.0
	p._poison_dps = 0.0
	p.stances.clear()
	p.barrier = 0.0
	p.resolve = 0.0
	p.potions = {}
	p.food = Player.MAX_FOOD
	p.target = null
	p._apply_level_stats()
	p.hp = p.max_hp
	p._sync_companions()
	p.update_look()
	if b.order == "outrider" and p.kit != null:
		p.kit.toggle_mount()
	p.inventory.changed.emit()


static func _necro_prep(p: Player) -> void:
	## A Necromancer arrives with 90 souls (3 raises) and three strong level-25 kills to raise.
	var mk := p.kit as MageKit
	if mk == null:
		return
	mk.souls = NECRO_SOULS
	for kind in NECRO_KILLS:
		if not Monsters.MONSTERS.has(kind):
			continue
		var e := Spawner.spawn(kind, p.global_position + Vector2(0, 3000), 25)
		mk._remember_kill(e)
		e.remove_from_group("creatures")
		e.queue_free()
