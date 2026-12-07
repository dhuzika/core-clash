class_name Player
extends Creature
## League-style controls:
##   Right click ground        move there (steers around obstacles)
##   Right click monster       chase it and auto-attack
##   Right click tree/rock/... walk over and gather;  door = open/close
##   Shift + right click       dismantle your building
##   Left click                inspect  (or place the selected building)
##   Q W E R                   your 4 active skills, aimed at the mouse
##   K                         skill trees (knight passives + weapon classes)
##   A or X, then left click   attack the monster closest to the click (attack-move)
##   S                         stop
##   Right click a backpack item  eat / drink / equip, or pick a building (then left click to place)
##
## Knight: weapon skills only work while holding that weapon class (shield = off-hand).
## Weapon XP comes from fighting with a class; each weapon level = 1 point in its tree.
## Character levels give knight-tree points. No respec.

const BAG := 30
const SLOT_WEAPON := 30
const SLOT_ARMOR := 31
const SLOT_BOOTS := 32
const SLOT_OFFHAND := 33
const SLOT_RING1 := 34
const SLOT_RING2 := 35
const SLOT_AMULET := 36
const SLOT_AMMO := 37      # equipped special arrows (bows + crossbows)
const BUILD_RANGE := 3
const RESPAWN_TIME := 5.0
const MAX_FOOD := 1200.0
const ATTACK_RANGE := 26.0
const INTERACT_RANGE := 48.0
const PICKUP_RANGE := 20.0
const AMOVE_PICK_RADIUS := 160.0
const AMOVE_ACQUIRE := 110.0
const MAX_WEAPON_LEVEL := 25   # 1-9: learn the skills, then points for upgrades
const MOVE_SKILLS := ["lunge", "vault", "shadow_step", "shield_bash", "charge"]
const BEASTS := ["wolf", "dire_wolf", "fox", "black_bear", "boar", "giant_spider", "huge_ant", "werewolf", "porcupine"]

var player_class := "knight"
var inventory := Inventory.new(38, BAG)
var selected := -1
var food := 360.0
var target: Creature = null
var xp := 0

# ---- skills
var loadout: Array[String] = ["cleave", "block", "thrust", ""]  # R = your order ultimate
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var skills_owned: Dictionary = {}       # id -> true (weapon-class skills)
var skill_ranks: Dictionary = {}        # id -> upgrade rank 1..3 (active skills)
var weapon_xp: Dictionary = {}          # class -> xp toward next level
var weapon_level: Dictionary = {}       # class -> level
var _last_skill := ""
var _skill_combo := false

# ---- knight orders (sub-classes)
var orders: Dictionary = {"bastion": 0, "blood": 0, "constellation": 0}
var char_class := "knight"       # knight / archer / mage
var kit: ClassKit = null         # class-only mechanics: ArcherKit (horse, tailwind...) / MageKit (undead, elements, time)
var element := ""                # Elemental Mage: fire / water / air, chosen at 25 points (forever)
const HEAL_POTION_CD := 3.0      # healing potions (and elixirs) share this cooldown
var _heal_cd := 0.0
const PVP_DAMAGE_MULT := 0.6     # every hit from the other player deals 60% (PvE damage is unchanged)
# PvP balance (the duel lab, tools/duel_sim.sh): extra factors on top of PVP_DAMAGE_MULT, by the
# attacker's class and the weapon type in their hand. 1.0 = unchanged. Monsters are never affected.
const PVP_CLASS_MULT := {"alien": 1.2, "human": 1.2}
const PVP_WEAPON_MULT := {"rifle": 0.8, "launcher": 0.85, "runes": 0.85, "scepter": 0.92,
	"lash": 1.2, "psi": 1.2, "knife": 1.7, "glaive": 1.15, "smg": 1.3, "claws": 1.1, "blade": 1.2, "fist": 1.4,
	"spear": 1.2, "sling": 1.35, "minigun": 1.15, "flamer": 1.2, "robot": 0.85}
const PVP_SUMMON_MULT := 0.6     # companions, undead, robots and other summons hitting a player (= a player's own hits)
const PVP_TAKEN_MULT := {"bastion": 0.75, "juggernaut": 0.85, "chronomancer": 0.9}   # by your Main Order: damage you take from players
# heavy guns that must stand still to fire (they can't kite or dodge): their users take less from players
const PVP_TAKEN_WEAPON := {"minigun": 0.75, "flamer": 0.7}
const PVP_ARMOR_K := 40.0        # PvP: armor cuts a share, defense / (defense + 40), instead of a flat amount per hit
                                 # (flat armor left fast weapons doing 1 damage a bullet): 7 def = 15%, 20 def = 33%
var _pvp_hit_frame := -100        # frame of the last hit taken from the other player
var _dot_src := ""                # the skill that poisoned / bled / burned us (arena report)
var _dot_by: Player = null
var remote := false              # 1v1 host: this Player is the raider, driven by the other computer
var net_proxy := false           # 1v1 raider's own screen: a mirror of the host's copy; input goes to the host
var peer_id := 0
var net_aim := Vector2.ZERO      # remote: where the raider's mouse is
var net_hold := false            # remote: raider holding right click
var _barrage_t := 0.0
var struct_target := Vector2i(-99999, -99999)   # an enemy building you're attacking (raids)
const NO_CELL := Vector2i(-99999, -99999)
var manning := NO_CELL   # the ballista / stone thrower you ride (left click fires it)
var _reload_msg_t := 0.0
var resolve := 0.0
var barrier := 0.0                      # absorbs damage first (Aegis, Sanguine Armor)
var companions: Dictionary = {}         # "hunter"/"bear"/"serpent" -> Ally
var _comp_respawn: Dictionary = {}      # kind -> seconds until it returns
var _comp_sync_t := 2.0                 # every 2s: re-summon companions that vanished without dying
var _ult_cd := 0.0
var look_order := ""                    # which order you look like ("" = plain)
var _aura: Node2D

# ---- stances + combat state
var stances: Dictionary = {}            # "block" / "parry" / ... -> seconds left
var _whirl_tick := 0.0
var _since_combat := 99.0
var _still_t := 0.0
var _flow := 0
var _pound_target: Creature = null
var _pound := 0
var _rage := 0
var _rage_t := 0.0
var _riposte := false
var _retaliation := false
var _invuln_t := 0.0
var _coat_poison_t := 0.0
var _coat_slime := 0
var _vault_t := 0.0
var _vault_len := 0.35
var _fortress_t := 0.0
var _fortress_cd := 0.0
var _frenzy_t := 0.0
var _frenzy_cd := 0.0
var _unbreak_cd := 0.0
var _bloodlet_t := 0.0
var _avatar_t := 0.0
const AVATAR_LEN := 12.0       # Crimson Avatar buffs
const AVATAR_IMMORTAL := 6.0   # ...but you can only not-die for the first 5s
var _avatar_active := false
var _flying := false
var _citadel_t := 0.0
var _hunt_t := 0.0
var _starbound_t := 0.0
var _starfall_t := 20.0
var _aegis_t := 20.0
var _aura_t := 1.0
var _blood_paid := false
var _blood_spent: Array = []            # [time, hp] for Transfusion
var _bolt_count := 0
var _blood_debt := 0                    # Blood Price uses in a row (each costs more)
var _blood_debt_t := 0.0
var respawn_point := Vector2.INF        # moves to where you are every 2 minutes
var _respawn_tick := 120.0
var _hold_move := false                 # right mouse held: keep walking toward the cursor
var _hold_t := 0.0
var potions: Dictionary = {}            # buff key -> [value, seconds left]
var item_cd: Dictionary = {}            # gear item id -> cooldown left

var _action: Dictionary = {}
var _attack_cd := 0.0
var _windup := -1.0
var _repath_t := 0.0
var own_doors: Array = []   # Raid vs Bot: the defender bot's doors (it paths through them and opens them)
var _regen_t := 0.0
var _respawn_t := 0.0
var _progress: Node2D
var _light: PointLight2D
var amove_armed := false
var _amove_point: Variant = null


func _ready() -> void:
	add_to_group("players")
	if team == "monster":   # Creature default; a raider sets "raider" before entering the tree
		team = "player"
	display_name = "You"
	level = 1
	speed = 125.0
	radius = 8.0
	_setup_body("res://assets/creatures/player.png", 2)
	_progress = ProgressBarDraw.new()
	_progress.player = self
	_progress.position = Vector2(0, -41)
	_progress.z_index = 26
	add_child(_progress)
	_aura = OrderAura.new()
	_aura.player = self
	_aura.z_index = -1
	add_child(_aura)
	_light = PointLight2D.new()
	_light.texture = Game.light_texture()
	_light.texture_scale = 0.7
	_light.set_meta("base_energy", 0.45)
	_light.add_to_group("world_lights")
	add_child(_light)
	if not remote:   # the raider on the host has no camera of its own
		var cam := Camera2D.new()
		cam.zoom = Vector2(1.8, 1.8)
		cam.offset = Vector2(Hud.PANEL_W / 2.0, Hud.BOTTOM_H / 2.0) / cam.zoom.x  # centre on the game area, not under the side panel
		add_child(cam)
	for cls in Skills.ALL_CLASSES:
		weapon_level[cls] = 1
		weapon_xp[cls] = 0
	for cls in Skills.classes_for(char_class):
		skills_owned[Skills.STARTERS[cls]] = true
	for it in [["copper_axe", 1], ["copper_pickaxe", 1], ["berries", 5], ["torch", 4]]:
		inventory.add(it[0], it[1])
	inventory.slots[SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	inventory.changed.connect(func(): if max_hp > 0.0: _apply_level_stats())


# ================================================================ class / skill state
# the starting (apprentice) weapon of every weapon class: chosen on the class screen
const APPRENTICE := {"sword": "apprentice_sword", "spear": "apprentice_spear", "club": "apprentice_club", "axe": "apprentice_axe",
	"dagger": "apprentice_dagger", "shield": "apprentice_shield", "shortbow": "apprentice_shortbow", "longbow": "apprentice_longbow",
	"crossbow": "apprentice_crossbow", "sling": "apprentice_sling", "knife": "apprentice_knife", "quiver": "apprentice_quiver",
	"staff": "apprentice_staff", "wand": "apprentice_wand", "scepter": "apprentice_scepter", "ritual": "apprentice_ritual_dagger",
	"runes": "apprentice_runes", "tome": "apprentice_tome",
	"claws": "apprentice_claws", "glaive": "apprentice_glaive", "blaster": "apprentice_blaster", "psi": "apprentice_psi_focus",
	"lash": "apprentice_lash", "carapace": "apprentice_carapace",
	"blade": "apprentice_mono_blade", "fist": "apprentice_power_fist", "rifle": "apprentice_rail_rifle", "smg": "apprentice_pulse_smg",
	"launcher": "apprentice_rocket_launcher", "shield_gen": "apprentice_shield_gen",
	"carbine": "apprentice_carbine", "shotgun": "apprentice_shotgun", "minigun": "apprentice_minigun", "flamer": "apprentice_flamethrower",
	"riot_shield": "apprentice_riot_shield",
	"drone": "apprentice_drone", "robot": "apprentice_robot", "aircraft": "apprentice_aircraft"}
const DEFAULT_START := {"knight": "sword", "archer": "shortbow", "mage": "wand", "alien": "claws", "android": "blade", "human": "carbine"}
# which world each class lives in (picking a class from another world swaps the map)
const CLASS_WORLD := {"knight": "medieval", "archer": "medieval", "mage": "medieval", "alien": "scifi", "android": "scifi", "human": "scifi"}
const DEFAULT_OFFHAND := {"archer": "apprentice_quiver", "mage": "apprentice_tome", "alien": "apprentice_carapace", "android": "apprentice_shield_gen", "human": "apprentice_riot_shield"}
const OFFHAND_CLASSES := ["shield", "quiver", "tome", "carapace", "shield_gen", "riot_shield"]
const SHIELD_LIKE := ["carapace", "shield_gen", "riot_shield"]   # off-hands that are "shield": true items with their own skill class


func become_class(cls: String, start := "") -> void:
	## Switch the character class (chosen on the class screen). Resets skills and orders.
	## `start` = the weapon class you start with (its apprentice weapon is equipped, its skill goes on Q).
	if cls == char_class and start == "":
		return
	if start == "" or not start in Skills.classes_for(cls):
		start = DEFAULT_START.get(cls, "sword")
	char_class = cls
	orders = {}
	for o in Orders.for_class(cls):
		orders[o] = 0
	skills_owned.clear()
	skill_ranks.clear()
	for c in Skills.classes_for(cls):
		skills_owned[Skills.STARTERS[c]] = true
	look_order = ""
	element = ""
	if kit != null:   # a new class brings its own kit
		kit.dismount()
		kit.queue_free()
		kit = null
	var defaults: Array = ["cleave", "block", "thrust"]
	if cls == "archer":
		defaults = ["quickdraw", "fire_arrow", "slash"]
		inventory.add("fire_arrows", 5)
		sprite.texture = load("res://assets/creatures/archer.png")
		kit = ArcherKit.new()
		add_child(kit)
	elif cls == "mage":
		defaults = ["magic_missiles", "mana_shield", "arcane_burst"]
		sprite.texture = load("res://assets/creatures/mage.png")
		kit = MageKit.new()
		add_child(kit)
	elif cls == "alien":
		defaults = ["lacerate", "harden", "plasma_sweep"]
		sprite.texture = load("res://assets/creatures/alien.png")
		kit = AlienKit.new()
		add_child(kit)
	elif cls == "android":
		defaults = ["mono_slash", "energy_barrier", "rail_shot"]
		sprite.texture = load("res://assets/creatures/android.png")
		kit = AndroidKit.new()
		add_child(kit)
	elif cls == "human":
		defaults = ["blaster_burst", "riot_block", "buckshot"]
		sprite.texture = load("res://assets/creatures/human.png")
		kit = HumanKit.new()
		add_child(kit)
	else:
		sprite.texture = load("res://assets/creatures/player.png")
	# starting gear: the class's usual weapon (+ quiver / tome), with your chosen apprentice weapon equipped
	var main_id: String = APPRENTICE[DEFAULT_START.get(cls, "sword")]
	var off_id: String = DEFAULT_OFFHAND.get(cls, "")
	var chosen: String = APPRENTICE[start]
	if start in OFFHAND_CLASSES:
		off_id = chosen
	else:
		if chosen != main_id:
			inventory.add(main_id, 1)   # keep the usual one in the backpack too
		main_id = chosen
		if Items.get_def(chosen).get("two_handed", false) and off_id != "":
			inventory.add(off_id, 1)   # two hands: the quiver / tome waits in the backpack
			off_id = ""
	inventory.slots[SLOT_WEAPON] = {"id": main_id, "count": 1}
	inventory.slots[SLOT_OFFHAND] = {"id": off_id, "count": 1} if off_id != "" else null
	var q: String = Skills.STARTERS[start]
	var lo: Array[String] = [q]
	for d in defaults:
		if d != q and lo.size() < 3:
			lo.append(d)
	lo.append("")
	loadout = lo
	cooldowns = [0.0, 0.0, 0.0, 0.0]
	_ult_cd = 0.0
	_sync_companions()
	inventory.changed.emit()


func class_title() -> String:
	return {"archer": "Archer", "mage": "Mage", "alien": "Alien", "android": "Android", "human": "Human"}.get(char_class, "Knight")


func weapon_def() -> Dictionary:
	var w = inventory.slots[SLOT_WEAPON]
	return Items.get_def(w["id"]) if w != null else {}


func weapon_class() -> String:
	return String(weapon_def().get("class", ""))


func has_shield() -> bool:
	var s = inventory.slots[SLOT_OFFHAND]
	return s != null and Items.get_def(s["id"]).get("shield", false)


func has_quiver() -> bool:
	var s = inventory.slots[SLOT_OFFHAND]
	return s != null and Items.get_def(s["id"]).get("quiver", false)


func has_tome() -> bool:
	var s = inventory.slots[SLOT_OFFHAND]
	return s != null and Items.get_def(s["id"]).get("tome", false)


func choose_element(el: String) -> void:
	## Elemental Mage, at 15 points (its mini ultimate): pick fire, water or air. Forever.
	if _net("choose_element", [el]):
		element = el
		return
	if element != "" or not el in Orders.ELEMENTS or int(orders.get("elemental", 0)) < Orders.MINI_ULT_AT:
		return
	element = el
	_ult_cd = 0.0
	var col: Color = Orders.ELEMENT_COLORS[el]
	Effect.ring(global_position, col, 50.0, 0.7)
	msg("You are bound to %s. Your ultimates: %s." % [Orders.ELEMENT_NAMES[el].to_upper(),
		", ".join(Orders.ELEMENT_ULTS[el].map(func(u): return u.name))], col)
	update_look()


func offhand_class() -> String:
	var s = inventory.slots[SLOT_OFFHAND]
	return String(Items.get_def(s["id"]).get("class", "")) if s != null else ""


func holds_class(cls: String) -> bool:
	if cls == "shield":
		return has_shield() and not offhand_class() in SHIELD_LIKE
	if cls in SHIELD_LIKE:
		return has_shield() and offhand_class() == cls
	if cls == "tome":
		return has_tome()
	if cls == "quiver":
		return has_quiver() and weapon_def().get("ranged", false)
	return weapon_class() == cls


func is_ranged() -> bool:
	return weapon_def().get("ranged", false)


func arrow_speed_mult() -> float:
	return kit.arrow_speed_mult() if kit != null else 1.0


func dodge_projectile() -> bool:
	return has_milestone("eye_of_storm") and randf() < 0.25


func has_skill(id: String) -> bool:
	return skills_owned.has(id) and holds_class(Skills.DEFS[id].class)


func has_milestone(id: String) -> bool:
	return Orders.has_milestone(orders, id)


func order_minor(key: String) -> float:
	return Orders.minor_total(orders, key)


const MINI_POWER := 0.5   # a mini ultimate (15 points): half as strong...
const MINI_CD := 1.5      # ...and a 50% longer cooldown
var ult_power := 1.0      # read by every ultimate while it's cast: 1 = full, MINI_POWER = the mini version


func current_ultimate() -> Dictionary:
	var u := Orders.ultimate(orders)
	if u.has("element_ult"):
		if element == "":
			u["choose"] = true
			u["name"] = "Choose your element"
			u["desc"] = "Open the skill panel (Tab) and choose FIRE, WATER or AIR."
			return u
		var eu := Orders.element_ult(element, int(u.element_ult))
		for k in eu:
			u[k] = eu[k]
	if u.get("mini", false):
		u["name"] = "Mini " + String(u.name)
		u["cd"] = float(u.get("cd", 20.0)) * MINI_CD
		u["desc"] = "MINI ULTIMATE (15 points, until the real one at 25): half as strong, 50%% longer cooldown. %s" % String(u.get("desc", ""))
	return u


func knight_points() -> int:
	var spent := 0
	for o in orders:
		spent += int(orders[o])
	return level - spent


func weapon_points(cls: String) -> int:
	var spent := 0
	for id in skills_owned:
		if Skills.DEFS[id].class == cls and Skills.DEFS[id].tier > 1:
			spent += 1
	for id in skill_ranks:
		if Skills.DEFS[id].class == cls:
			spent += int(skill_ranks[id])
	return (int(weapon_level[cls]) - 1) - spent


func skill_rank(id: String) -> int:
	return int(skill_ranks.get(id, 0))


func class_complete(cls: String) -> bool:
	for id in Skills.of_class(cls):
		if not skills_owned.has(id):
			return false
	return true


func can_upgrade_skill(id: String) -> String:
	var d: Dictionary = Skills.DEFS[id]
	if d.kind == "passive":
		return "Passives don't upgrade."
	if not class_complete(d.class):
		return "Learn every %s skill first." % Skills.CLASS_NAMES[d.class]
	if skill_rank(id) >= Skills.MAX_RANK:
		return "Fully upgraded."
	if weapon_points(d.class) <= 0:
		return "No %s points. Keep fighting with a %s." % [Skills.CLASS_NAMES[d.class], Skills.CLASS_NAMES[d.class].to_lower()]
	return ""


func upgrade_skill(id: String) -> bool:
	if _net("upgrade_skill", [id]):
		return true
	if can_upgrade_skill(id) != "":
		return false
	skill_ranks[id] = skill_rank(id) + 1
	Game.message("%s upgraded to rank %d!" % [Skills.DEFS[id].name, skill_ranks[id]], Color(1, 0.85, 0.4))
	return true


func can_learn_skill(id: String) -> String:
	var d: Dictionary = Skills.DEFS[id]
	if skills_owned.has(id):
		return "Already learned."
	if int(weapon_level[d.class]) < int(Skills.TIER_LEVEL[d.tier]):
		return "Needs %s level %d." % [Skills.CLASS_NAMES[d.class], Skills.TIER_LEVEL[d.tier]]
	if weapon_points(d.class) <= 0:
		return "No %s points. Fight with a %s to level it." % [Skills.CLASS_NAMES[d.class], Skills.CLASS_NAMES[d.class].to_lower()]
	return ""


func learn_skill(id: String) -> bool:
	if _net("learn_skill", [id]):
		return true
	if can_learn_skill(id) != "":
		return false
	skills_owned[id] = true
	Game.message("Learned %s!" % Skills.DEFS[id].name, Color(1, 0.9, 0.5))
	return true


func add_order_point(o: String) -> bool:
	if _net("add_order_point", [o]):
		return true
	if not orders.has(o) or knight_points() <= 0 or Orders.can_add(o, orders) != "":
		return false
	orders[o] = int(orders[o]) + 1
	var n: int = orders[o]
	_apply_level_stats()
	if Orders.is_milestone(n):
		var m := Orders.milestone_at(o, n)
		var col: Color = Orders.ORDERS[o].color
		Game.message("%s: %s%s" % [Orders.ORDERS[o].name, m.name, " — new ultimate on R!" if m.get("ult", false) else ""], col)
		Effect.ring(global_position, col, 40.0, 0.6)
		_ult_cd = 0.0
		_sync_companions()
	update_look()
	return true


func update_look() -> void:
	if char_class != "knight":
		_update_archer_look()
		return
	## Your Main Order decides your armor; before that, the order with the most points (5+).
	var o := Orders.main_order(orders)
	if o == "":
		var best := 4
		for k in orders:
			if int(orders[k]) > best:
				best = int(orders[k])
				o = k
	if o == look_order:
		return
	look_order = o
	sprite.texture = load("res://assets/creatures/%s.png" % ("knight_" + o if o != "" else "player"))
	if o != "":
		Effect.ring(global_position, Orders.ORDERS[o].color, 34.0, 0.6)


func _update_archer_look() -> void:
	var o := Orders.main_order(orders)
	if o == "":
		var best := 4
		for k in orders:
			if int(orders[k]) > best:
				best = int(orders[k])
				o = k
	if o == look_order:
		return
	look_order = o
	sprite.texture = load("res://assets/creatures/%s.png" % ((char_class + "_" + o) if o != "" else char_class))
	if o != "":
		Effect.ring(global_position, Orders.ORDERS[o].color, 34.0, 0.6)


func look_tier() -> int:
	## 0-3: how strong the order aura is (grows at 25 / 50 / 75 points).
	if look_order == "":
		return 0
	return mini(int(orders[look_order]) / 25, 3)


func set_loadout(slot: int, id: String) -> void:
	if _net("set_loadout", [slot, id]):
		return
	## Q/W/E take learned weapon actives; R is always your order ultimate.
	if slot > 2 or not skills_owned.has(id) or Skills.DEFS[id].kind == "passive":
		return
	for i in 3:
		if loadout[i] == id:
			loadout[i] = ""
	loadout[slot] = id
	cooldowns[slot] = 0.0


func gain_weapon_xp(cls: String, amount: float) -> void:
	if cls == "" or not weapon_level.has(cls) or int(weapon_level[cls]) >= MAX_WEAPON_LEVEL:
		return
	amount *= 1.0 + potion("learning")
	weapon_xp[cls] = int(weapon_xp[cls]) + maxi(1, int(amount))
	while int(weapon_level[cls]) < MAX_WEAPON_LEVEL and int(weapon_xp[cls]) >= Skills.xp_to_next(int(weapon_level[cls])):
		weapon_xp[cls] = int(weapon_xp[cls]) - Skills.xp_to_next(int(weapon_level[cls]))
		weapon_level[cls] = int(weapon_level[cls]) + 1
		Game.message("%s level %d! (+1 %s point — press Tab)" % [Skills.CLASS_NAMES[cls], weapon_level[cls], Skills.CLASS_NAMES[cls].to_lower()], Color(0.8, 0.9, 1))
		Game.float_text(global_position + Vector2(0, -60), "%s %d" % [Skills.CLASS_NAMES[cls], weapon_level[cls]], Skills.CLASS_COLORS[cls])


# ================================================================ stats
static func xp_to_next(lvl: int) -> int:
	## Tuned for ~level 25 after 30 minutes of normal play.
	return int(8.0 * pow(lvl, 1.5) + 15.0)


func power() -> float:
	return 1.0 + 0.05 * (level - 1)   # slower growth: fights last longer


func _apply_level_stats() -> void:
	var first := max_hp <= 0.0
	max_hp = (100.0 + 14.0 * (level - 1) + order_minor("max_hp_flat") + gear_stat("max_hp") + (kit.max_hp_bonus() if kit != null else 0.0)) * (1.0 + order_minor("hp_pct"))
	hp = max_hp if first else minf(hp, max_hp)


static func level_cap() -> int:
	## 0 = no cap. In a 1v1, nobody passes the battle's cap (30 in the early game) until it ends.
	return Game.match_mgr.level_cap() if Game.match_mgr != null and is_instance_valid(Game.match_mgr) else 0


func at_level_cap() -> bool:
	var cap := level_cap()
	return cap > 0 and level >= cap


var _cap_told := false

func gain_xp(n: int) -> void:
	if dead or n <= 0:
		return
	xp += n
	Game.float_text(global_position + Vector2(0, -44), "+%d xp" % n, Color(0.75, 0.6, 1.0))
	check_level_ups()


func check_level_ups() -> void:
	## Levels up while there is enough xp. At the battle's level cap the xp is kept (banked) for later.
	if at_level_cap() and xp >= xp_to_next(level) and not _cap_told:
		_cap_told = true
		Game.message("Level cap %d reached for this battle. Extra xp is saved and counts once the battle ends." % level_cap(), Color(1, 0.8, 0.4))
	while xp >= xp_to_next(level) and not at_level_cap():
		xp -= xp_to_next(level)
		level += 1
		_apply_level_stats()
		hp = max_hp
		Effect.ring(global_position, Color(1, 0.9, 0.4), 40.0, 0.6)
		Game.float_text(global_position + Vector2(0, -52), "LEVEL %d!" % level, Color(1, 0.9, 0.3))
		Game.message("You reached level %d! (+1 %s point — press Tab)" % [level, class_title().to_lower()], Color(1, 0.9, 0.4))


func attack_damage() -> float:
	var d := float(weapon_def().get("damage", 3)) * power()
	var cls := weapon_class()
	if cls == "sword" and skills_owned.has("sword_edge"):
		d *= 1.15
	if cls == "club" and skills_owned.has("club_heavy"):
		d *= 1.25
	if stances.has("berserk"):
		d *= 1.2
	if has_milestone("resolve"):
		d *= 1.0 + 0.003 * resolve
	var hp_k := hp / max_hp
	if hp_k < 0.5:
		d *= 1.0 + order_minor("low_hp_dmg")
	if has_milestone("deaths_door"):
		d *= 1.0 + 0.6 * (1.0 - hp_k)
	if _bloodlet_t > 0.0:
		d *= 1.65
	if _avatar_t > 0.0:
		d *= 1.78
	if has_milestone("night_sky") and Game.is_night():
		d *= 1.15
	if has_milestone("constellation_link") and _companion_count() >= 3:
		d *= 1.15
	d *= 1.0 + potion("strength") + gear_stat("dmg_pct")
	if cls == "knife" and skills_owned.has("kn_edge"):
		d *= 1.15
	if cls == "crossbow" and skills_owned.has("cb_heavy"):
		d *= 1.2
	if cls == "longbow" and skills_owned.has("lb_steady") and _still_t >= 1.0:
		d *= 1.2
	if kit != null:
		d *= kit.damage_mult()
	if has_status("weaken"):   # cursed (Hex, Curse of Weakness) in a 1v1
		d *= 0.85
	if has_status("inked"):    # Ink Storm in a 1v1
		d *= 0.6
	return d


const EFFECT_ICONS := {"speed": "swiftness_potion", "strength": "strength_potion", "stoneskin": "stoneskin_potion",
	"night_eye": "night_eye_potion", "learning": "brain_tonic"}
const EFFECT_NAMES := {"speed": "Swiftness  +%d%% speed", "strength": "Strength  +%d%% damage", "stoneskin": "Stoneskin  +%d defense",
	"night_eye": "Night Eye", "learning": "Learning  +%d%% weapon XP"}
var _net_fx: Array = []   # raider's screen: the effects the host says we have


func active_effects() -> Array:
	## Potion effects (and other timed buffs) for the HUD: [icon item id, text, seconds left (-1 = counts hits)].
	if net_proxy:
		return _net_fx
	var out := []
	for k in potions:
		var v := float(potions[k][0])
		var fmt: String = EFFECT_NAMES.get(k, String(k).capitalize())
		var txt := fmt % (v if k == "stoneskin" else roundi(v * 100.0)) if fmt.contains("%") else fmt
		out.append([EFFECT_ICONS.get(k, "gem"), txt, float(potions[k][1])])
	if _buff_regen_t > 0.0:
		out.append(["troll_tonic", "Regeneration  +%d HP/s" % roundi(_buff_regen_rate), _buff_regen_t])
	if _coat_poison_t > 0.0:
		out.append(["poison_coating", "Poisoned weapon", _coat_poison_t])
	if _coat_slime > 0:
		out.append(["slime_coating", "Slippery armor: 25%% dodge (%d hits left)" % _coat_slime, -float(_coat_slime)])
	out.append_array(ult_buffs())
	return out


func ult_buffs() -> Array:
	## Ultimates (and last-stand passives) that are running on you right now.
	## Icon ids starting with "skill:" come from assets/skills (the HUD draws these with a gold label).
	var out := []
	if _invuln_t > 0.0:
		out.append(["skill:retribution", "Invulnerable", _invuln_t])
	if _citadel_t > 0.0:
		out.append(["skill:citadel", "Citadel: 70% less damage, reflect 65% of hits", _citadel_t])
	if _fortress_t > 0.0:
		out.append(["skill:citadel", "Living Fortress: 80% less damage, rooted", _fortress_t])
	if _bloodlet_t > 0.0:
		out.append(["skill:bloodletting", "Bloodletting: +65% damage, hits bleed, double lifesteal", _bloodlet_t])
	if _avatar_t > 0.0:
		var immortal := _avatar_t - (AVATAR_LEN - AVATAR_IMMORTAL)
		var txt := "Crimson Avatar: +78% damage, cleave, 39% lifesteal"
		if immortal > 0.0:
			txt += " (can't die for %ds more)" % ceili(immortal)
		out.append(["skill:crimson_avatar", txt, _avatar_t])
	if _frenzy_t > 0.0:
		out.append(["skill:crimson_avatar", "Crimson Frenzy: can't fall below 1 HP, 40% faster attacks", _frenzy_t])
	if _hunt_t > 0.0:
		out.append(["skill:call_the_hunt", "Call the Hunt: companions deal double damage", _hunt_t])
	if _starbound_t > 0.0:
		out.append(["skill:starbound_blade", "Starbound Blade: hits fire star bolts and poison, +20% defense", _starbound_t])
	if kit != null:
		out.append_array(kit.active_buffs())
	return out


func potion(key: String) -> float:
	return float(potions[key][0]) if potions.has(key) else 0.0


func has_charm(id: String) -> bool:
	for i in inventory.bag_indices():
		var s = inventory.slots[i]
		if s != null and Items.get_def(s["id"]).get("charm", "") == id:
			return true
	return false


var _spin := 0.0          # minigun spin-up (0 .. SPIN_MAX): fires faster the longer you shoot
var _last_shot_t := -99.0
const SPIN_MAX := 2.0


func pvp_taken_factor() -> float:
	## How much of a player's (or their summon's) hit you take, from your Main Order and the gun in your hands.
	var o := Orders.main_order(orders)
	if o == "":
		o = _top_order()
	return float(PVP_TAKEN_MULT.get(o, 1.0)) * float(PVP_TAKEN_WEAPON.get(weapon_class(), 1.0))


func _top_order() -> String:
	var best := ""
	for o in orders:
		if best == "" or int(orders[o]) > int(orders[best]):
			best = o
	return best


func heavy_gun() -> bool:
	## Minigun / flamethrower: keeps firing while you walk (a bit slower), at the nearest foe in range.
	var wd := weapon_def()
	return wd.get("spin", false) or wd.get("flame", false)


func _walk_fire() -> void:
	var t: Creature = nearest_enemy(global_position, reach() + radius)
	if t == null or (t is Enemy and not t.hostile) or not _sight_clear(t):
		return
	fire_arrow(t, 1.0)
	_attack_cd = attack_speed()


func windup_time() -> float:
	## The pause before a basic attack lands: 0.18s, but never more than a third of the time between
	## attacks (an SMG, a spun-up minigun or a flamethrower would lose half their fire rate to it).
	return minf(0.18, attack_speed() * 0.33)


func attack_speed() -> float:
	var t := float(weapon_def().get("attack_speed", 1.0))
	if weapon_def().get("spin", false):
		if Game.time - _last_shot_t > 1.5:
			_spin = 0.0
		t /= 1.0 + _spin
	if weapon_class() == "club" and skills_owned.has("club_heavy"):
		t *= 1.1
	if stances.has("berserk"):
		t /= 1.5
	if _frenzy_t > 0.0:
		t /= 1.4
	if has_milestone("adrenal_surge") and hp < max_hp * 0.5:
		t /= 1.15
	t /= 1.0 + 0.06 * _flow + order_minor("atk_speed") + gear_stat("atk_speed")
	var wc := weapon_class()
	if (wc == "crossbow" and skills_owned.has("cb_reload")) or (wc == "sling" and skills_owned.has("sl_quick")) or (wc == "knife" and skills_owned.has("kn_quick")):
		t /= 1.15
	if has_quiver() and skills_owned.has("qv_draw"):
		t /= 1.1
	if kit != null:
		t /= kit.atk_speed_mult()
	return t


func situational_mult(e: Creature) -> float:
	var m := 1.0
	if _riposte:
		m *= 2.0
	if _retaliation:
		m *= 1.6
	if weapon_class() == "spear" and skills_owned.has("spear_impale") and e.velocity.length() > 20.0:
		m *= 1.35
	if weapon_class() == "club" and skills_owned.has("club_momentum") and e == _pound_target:
		m *= 1.0 + 0.1 * _pound
	if _rage > 0:
		m *= 1.0 + 0.06 * _rage
	if has_milestone("hemorrhage") and e._poison_t > 0.0:
		m *= 1.2
	if kit != null:
		m *= kit.target_mult(e)
	return m


func bonus_flat() -> float:
	return max_hp * 0.03 if has_milestone("juggernaut") else 0.0


func skill_mult(is_skill: bool) -> float:
	if not is_skill:
		return 1.0
	var m := 1.0 + order_minor("skill_dmg")
	if _blood_paid:
		m *= 1.2
	return m


func _gear() -> Array:
	var out := []
	for slot in [SLOT_ARMOR, SLOT_BOOTS, SLOT_OFFHAND, SLOT_RING1, SLOT_RING2, SLOT_AMULET]:
		var it = inventory.slots[slot]
		if it != null:
			out.append(Items.get_def(it["id"]))
	return out


func gear_stat(key: String) -> float:
	## Sum of a stat over armor, boots, off-hand, rings and amulet.
	var t := 0.0
	for g in _gear():
		var v = g.get(key, 0.0)
		t += float(v) if not v is bool else (1.0 if v else 0.0)
	return t


func poison_immune() -> bool:
	return gear_stat("poison_immune") > 0.0


func defense() -> float:
	var t := 0.0
	for g in _gear():
		t += float(g.get("armor", 0))
	if has_shield() and skills_owned.has("shield_bulwark"):
		t += 4.0
	t += order_minor("def")
	if has_milestone("resolve"):
		t += resolve * 0.08
	if has_milestone("iron_skin"):
		t *= 1.1
	if has_milestone("last_bastion") and hp < max_hp * 0.3:
		t *= 1.5
	if _starbound_t > 0.0:
		t *= 1.2
	if has_milestone("constellation_link") and _companion_count() >= 3:
		t *= 1.15
	t += potion("stoneskin")
	if kit != null:
		t += kit.defense_bonus()
	return t


func dodge_chance() -> float:
	var t := 0.25 if _coat_slime > 0 else 0.0
	for g in _gear():
		t += float(g.get("dodge", 0.0))
	t += order_minor("dodge")
	if weapon_class() == "knife" and skills_owned.has("kn_evade"):
		t += 0.12
	if kit != null:
		t += kit.dodge_bonus()
	return minf(t, kit.dodge_cap() if kit != null else 0.6)


func speed_bonus() -> float:
	var t := order_minor("move_spd")
	if weapon_class() == "shortbow" and skills_owned.has("sb_swift"):
		t += 0.1
	for g in _gear():
		var sp := float(g.get("speed", 0.0))
		if sp < 0.0 and has_milestone("iron_skin"):
			sp = 0.0
		t += sp
	if weapon_class() == "dagger" and skills_owned.has("dagger_swift"):
		t += 0.10
	if stances.has("evasion"):
		t += 0.3
	if stances.has("shield_wall"):
		t -= 0.4
	if heavy_gun() and Game.time - _last_shot_t < 0.4:
		t -= 0.2 if weapon_def().get("spin", false) else 0.1   # lugging a firing minigun / flamer
	t += potion("speed")
	return t


func trap_immune() -> bool:
	for g in _gear():
		if g.get("trap_immune", false):
			return true
	if kit != null and kit.trap_immune():
		return true
	return weapon_class() == "dagger" and skills_owned.has("dagger_traps")


func reach() -> float:
	if is_ranged():
		var rr := float(weapon_def().get("range", 200.0)) * arrow_speed_mult()
		if weapon_class() == "longbow" and skills_owned.has("lb_range"):
			rr += 60.0
		if stances.has("eagle_eye"):
			rr *= 1.4
		if kit != null:
			rr += kit.reach_bonus()
		return rr
	var r := float(weapon_def().get("reach", ATTACK_RANGE))
	if weapon_class() == "spear" and skills_owned.has("spear_reach"):
		r += 14.0
	if kit != null:
		r += kit.melee_reach_bonus()
	return r


func move_mult() -> float:
	if _vault_t > 0.0:
		return 1.0
	if not can_move() or _fortress_t > 0.0:
		return 0.0
	var slow_k := (0.55 if has_status("slow") else 1.0) * (0.12 if has_status("timeslow") else 1.0) * (0.6 if has_status("inked") else 1.0)
	var fast_k := 2.5 if Game.cheats.get("fast", false) and not remote else 1.0
	var kit_k := kit.speed_mult() if kit != null else 1.0
	return slow_k * buff_mult * (1.0 + speed_bonus()) * fast_k * kit_k


func poison(dps: float, t: float) -> void:
	## Poison / burn / bleed has no attacker, but it lands in the same frame as the hit that
	## applied it: if that hit came from the other player, the damage over time is PvP-scaled too.
	if Engine.get_process_frames() - _pvp_hit_frame <= 1:
		dps *= PVP_DAMAGE_MULT
	if CombatLog.source != "":   # the arena report files its ticks under the skill that applied it
		_dot_src = CombatLog.source
		_dot_by = CombatLog.who
	super(dps, t)


func add_status(n: String, t: float) -> void:
	if n == "stun" or n == "root":
		if stances.has("block") and skills_owned.has("shield_steady"):
			return
		if _fortress_t > 0.0 or _citadel_t > 0.0:
			return
		if has_milestone("hold_the_line") and _still_t >= 0.5:
			return
		if has_milestone("unbreakable"):
			t *= 0.5
	if kit != null:
		t *= kit.status_mult(n)
		if t <= 0.0:
			return
	CombatLog.status(self, n, t)
	super(n, t)


func has_station(station: String) -> bool:
	## A crafting station counts if it's in your backpack OR placed near you.
	for i in inventory.bag_indices():
		var s = inventory.slots[i]
		if s != null:
			var d := Items.get_def(s["id"])
			if d.has("place") and Defs.obj(Defs.object_id(String(d.place))).get("station", "") == station:
				return true
	return Game.world.station_near(cell(), station)


func tool_speed(tool: String) -> float:
	if tool == "":
		return 1.0
	var best := 0.0
	for i in inventory.bag_indices():
		var s = inventory.slots[i]
		if s != null and Items.get_def(s["id"]).get("tool", "") == tool:
			best = maxf(best, float(Items.get_def(s["id"]).get("speed", 1.0)))
	var w := weapon_def()
	if w.get("tool", "") == tool:
		best = maxf(best, float(w.get("speed", 1.0)))
	if tool == "axe" and skills_owned.has("axe_lumber"):
		best *= 2.0
	return best


func is_behind(e: Creature) -> bool:
	var to_me := (global_position - e.global_position).normalized()
	return e.facing.normalized().dot(to_me) < -0.3


func _near_campfire() -> bool:
	var c := cell()
	for y in range(c.y - 5, c.y + 6):
		for x in range(c.x - 5, c.x + 6):
			if Game.world.get_object(Vector2i(x, y)) == Defs.O_CAMPFIRE:
				return true
	return false


func _on_built_floor() -> bool:
	return Defs.ground(Game.world.get_ground(cell())).has("build")


# ================================================================ loop
func _process(delta: float) -> void:
	if dead:
		_respawn_t -= delta
		if _respawn_t <= 0.0:
			_respawn()
		return
	_survival(delta)
	var cd_k := kit.cd_tick_mult() if kit != null else 1.0
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta * cd_k)
	_apply_cheats()
	_reload_msg_t -= delta
	if manning != NO_CELL:   # knocked away, machine destroyed or dismantled: off it
		var mw := Game.world
		if not DefenseManager.mannable(Defs.obj(mw.get_object(manning))) or global_position.distance_to(mw.cell_pos(manning)) > INTERACT_RANGE + 40.0:
			leave_machine()
	for t in ["_attack_cd", "_coat_poison_t", "_rage_t", "_invuln_t", "_fortress_t", "_fortress_cd", "_frenzy_t", "_frenzy_cd",
			"_unbreak_cd", "_bloodlet_t", "_avatar_t", "_citadel_t", "_hunt_t", "_starbound_t", "_ult_cd", "_heal_cd"]:
		set(t, get(t) - delta)
	_since_combat += delta
	if _rage_t <= 0.0:
		_rage = 0
	if _avatar_active and _avatar_t <= 0.0:
		_avatar_active = false
		hp = maxf(1.0, hp * 0.85)  # Crimson Avatar ends: pay the price
		Game.message("The Crimson Avatar fades...", Color(1, 0.4, 0.4))
	if velocity.length() > 20.0:
		_still_t = 0.0
	else:
		_still_t += delta
	for s in stances.keys():
		stances[s] -= delta
		if stances[s] <= 0.0:
			stances.erase(s)
	for auto in ["barrage", "spellstorm"]:   # stances that keep firing on their own
		if stances.has(auto) and not has_status("frozen"):
			_barrage_t -= delta
			if _barrage_t <= 0.0:
				_barrage_t = 0.22 if auto == "barrage" else 0.2
				var bt: Creature = nearest_enemy(global_position, reach())
				if bt != null and is_ranged():
					fire_arrow(bt, float(Skills.ranked(auto, skill_rank(auto)).mult))
	if stances.has("whirlwind"):
		_whirl_tick -= delta
		if _whirl_tick <= 0.0:
			_whirl_tick = 0.3
			var d: Dictionary = Skills.ranked("whirlwind", skill_rank("whirlwind"))
			Effect.ring(global_position, Skills.CLASS_COLORS.sword, float(d.radius), 0.2)
			for e in Skills.in_circle(global_position, float(d.radius), team):
				Skills.hit(self, e, float(d.mult), d.merged({"class": "sword"}))
	_order_tick(delta)
	for k in potions.keys():
		potions[k][1] -= delta
		if potions[k][1] <= 0.0:
			potions.erase(k)
			Game.message("A potion wore off.", Color(0.8, 0.8, 0.9))
	for k in item_cd.keys():
		item_cd[k] -= delta
		if item_cd[k] <= 0.0:
			item_cd.erase(k)
	if _light:
		var see := potions.has("night_eye") or gear_stat("light") > 0.0
		_light.texture_scale = 1.8 if see else 0.7
		_light.set_meta("base_energy", 0.9 if see else 0.45)
	if _blood_debt > 0:
		_blood_debt_t -= delta
		if _blood_debt_t <= 0.0:
			_blood_debt -= 1
			_blood_debt_t = 8.0
	_respawn_tick -= delta
	if _respawn_tick <= 0.0 and not (Game.in_match() and Game.match_mgr.phase in ["staging", "raid", "over"]):
		_update_respawn_point()
	if _hold_move:
		var held := net_hold if remote else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if not held:
			_hold_move = false
		else:
			_hold_t -= delta
			if _hold_t <= 0.0 and (remote or not (Game.hud and Game.hud.mouse_over_ui())):
				_hold_t = 0.12
				move_to(aim_pos())
	_pickup()
	if Defs.obj(Game.world.get_object(cell())).get("web", false) and not trap_immune():
		add_status("slow", 0.4)
	if Defs.ground(Game.world.get_ground(cell())).get("bog", false) and inventory.slots[SLOT_BOOTS] == null:
		add_status("slow", 0.35)   # boots keep you out of the muck


func _order_tick(delta: float) -> void:
	## Per-frame order mechanics: Resolve decay, Aegis, auras, Starfall, companions.
	if has_milestone("resolve") and _since_combat > 4.0:
		resolve = maxf(0.0, resolve - 8.0 * delta)
	if has_milestone("aegis"):
		_aegis_t -= delta
		if _aegis_t <= 0.0:
			_aegis_t = 20.0
			barrier = maxf(barrier, max_hp * 0.15)
			Effect.ring(global_position, Orders.ORDERS.bastion.color, 22.0, 0.4)
	if _citadel_t > 0.0:
		resolve = 100.0
		for e in Skills.in_circle(global_position, 130.0, team):
			e.add_status("slow", 0.3)
			if e.global_position.distance_to(global_position) > 30.0:
				e.global_position = e.global_position.move_toward(global_position, 40.0 * delta)
	if _fortress_t > 0.0:
		for e in Skills.in_circle(global_position, 180.0, team):
			e.add_status("slow", 0.3)
	if has_milestone("vampiric_aura"):
		_aura_t -= delta
		if _aura_t <= 0.0:
			_aura_t = 1.0
			for e in Skills.in_circle(global_position, 80.0, team):
				var drain: float = e.max_hp * 0.01
				e.take_damage(drain, self)
				heal_quiet(drain)
	if has_milestone("starfall"):
		_starfall_t -= delta
		if _starfall_t <= 0.0:
			_starfall_t = 20.0
			var t := nearest_enemy(global_position, 320.0)
			if t != null:
				var at := t.global_position
				var dmg := attack_damage() * 3.0
				Effect.telegraph(at, Color(0.75, 0.8, 1.0), 40.0, 0.8)
				get_tree().create_timer(0.8).timeout.connect(func():
					Effect.burst(at, Color(0.85, 0.9, 1.0), 40.0)
					for e in Skills.in_circle(at, 40.0, team):
						e.take_damage(dmg, self))
	for kind in _comp_respawn.keys():
		_comp_respawn[kind] -= delta
		if _comp_respawn[kind] <= 0.0:
			_comp_respawn.erase(kind)
			_summon(kind)
	_comp_sync_t -= delta
	if _comp_sync_t <= 0.0:   # a companion freed some other way (no death, so no respawn timer) comes back
		_comp_sync_t = 2.0
		_sync_companions()


func _update_respawn_point() -> void:
	## Every 2 minutes your respawn moves to where you stand — if it's a safe moment.
	var busy := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead and e.state in ["chase", "windup", "lunging", "alert"] and e.global_position.distance_to(global_position) < 300.0:
			busy = true
	if busy or _since_combat < 6.0 or not Game.world.is_walkable_static(cell()) or Game.world.is_cave(cell()):
		_respawn_tick = 10.0  # try again soon
		return
	_respawn_tick = 120.0
	respawn_point = global_position
	Game.message("Respawn point updated.", Color(0.7, 0.9, 1))
	Effect.ring(global_position, Color(0.7, 0.9, 1), 26.0, 0.5)


func heal_quiet(amount: float) -> void:
	## Lifesteal-style healing (no floating number); overflow can become a blood barrier.
	var over := hp + amount - max_hp
	hp = minf(max_hp, hp + amount)
	if over > 0.0 and has_milestone("sanguine_armor"):
		barrier = minf(max_hp * 0.2, barrier + over * 0.5)


func _after_physics(delta: float) -> void:
	if kit != null and kit.frozen():
		stop()
		return
	if _vault_t > 0.0:
		_vault_t -= delta
		sprite.offset.y = (4.0 - 16.0) - sin(clampf(1.0 - _vault_t / maxf(_vault_len, 0.01), 0.0, 1.0) * PI) * 14.0
		if _vault_t <= 0.0:
			collision_mask = 1
			sprite.offset.y = 4.0 - 16.0
	if target != null and (not is_instance_valid(target) or target.dead):
		target = null
		_windup = -1.0
	if target == null and is_moving() and heavy_gun() and _attack_cd <= 0.0:
		_walk_fire()
	if target == null and _amove_point != null:
		var e := nearest_enemy(global_position, AMOVE_ACQUIRE)
		if e != null:
			target = e
		elif not is_moving():
			_amove_point = null
	if target != null:
		_combat(delta)
	elif struct_target != NO_CELL:
		_combat_struct(delta)
	elif not _action.is_empty():
		_do_action(delta)


func _combat(delta: float) -> void:
	if _windup >= 0.0:
		_windup -= delta
		face_toward(target.global_position)
		if _windup < 0.0:
			if is_ranged():
				fire_arrow(target, 1.0)
			else:
				_basic_hit(target)  # committed: lands even if the target stepped out of range
			_attack_cd = attack_speed()
		return
	if in_reach(target, reach()) and (not is_ranged() or _sight_clear(target)):
		if not (kit != null and kit.can_shoot_moving() and is_moving()):
			stop()
		face_toward(target.global_position)
		if _attack_cd <= 0.0:
			_windup = windup_time()
	else:
		_repath_t -= delta
		if _repath_t <= 0.0 or not is_moving():
			_repath_t = 0.25
			move_to(target.global_position)


func _combat_struct(delta: float) -> void:
	## Attack an enemy building: walk up (or into bow range), swing / shoot.
	var w := Game.world
	var c := struct_target
	if not w.can_damage_structure(c, team):
		struct_target = NO_CELL
		_windup = -1.0
		return
	var pos := w.cell_pos(c)
	if _windup >= 0.0:
		_windup -= delta
		face_toward(pos)
		if _windup < 0.0:
			_hit_structure(c)
			_attack_cd = attack_speed()
		return
	var rr := reach() + radius + 26.0 if not is_ranged() else reach()   # a building fills its whole tile
	if global_position.distance_to(pos) <= rr:
		stop()
		face_toward(pos)
		if _attack_cd <= 0.0:
			_windup = windup_time()
	else:
		_repath_t -= delta
		if _repath_t <= 0.0 or not is_moving():
			_repath_t = 0.3
			move_to(pos)


func _hit_structure(c: Vector2i) -> void:
	var w := Game.world
	var dmg := attack_damage() * randf_range(0.85, 1.15) * (1.5 if weapon_class() == "club" else 1.0)
	if not is_ranged():
		w.damage_structure(c, dmg, self)
		Effect.burst(w.cell_pos(c) + Vector2(0, -8), Color(1, 0.9, 0.7), 10.0)
		return
	var dir := (w.cell_pos(c) - global_position).normalized()
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = String(weapon_def().get("style", "arrow"))
	pr.position = global_position + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * float(weapon_def().get("proj_speed", 500.0))
	pr.max_range = reach() + 40.0
	pr.hit_radius = 5.0
	var me := self
	pr.on_impact = func(at: Vector2):
		var hc := w.world_to_cell(at + dir * 4.0)
		if w.can_damage_structure(hc, me.team):
			w.damage_structure(hc, dmg, me)
		elif w.can_damage_structure(c, me.team) and at.distance_to(w.cell_pos(c)) < 40.0:
			w.damage_structure(c, dmg, me)
	w.overlay.add_child(pr)


func _sight_clear(t: Creature) -> bool:
	return Game.world.line_clear(global_position, t.global_position, 2.0)


func ammo_count(id: String) -> int:
	var n := inventory.count_of(id)
	var a = inventory.slots[SLOT_AMMO]
	if a != null and a["id"] == id:
		n += int(a["count"])
	return n


func use_ammo(id: String) -> void:
	## Takes one arrow: from the equipped stack first, then the backpack.
	var a = inventory.slots[SLOT_AMMO]
	if a != null and a["id"] == id:
		inventory.take_from_slot(SLOT_AMMO)
	else:
		inventory.remove(id, 1)


const ARROW_FX := {
	"fire_arrows": {"explode": 32.0, "bleed": 3.0, "color": [1.0, 0.5, 0.15], "name": "fire"},
	"poison_arrows": {"poison": 4.0, "color": [0.6, 0.3, 0.9], "name": "poison"},
	"frost_arrows": {"slow": 1.5, "color": [0.6, 0.85, 1.0], "name": "frost"},
	"net_arrows": {"root_chance": 0.35, "root": 1.0, "color": [0.9, 0.9, 0.85], "name": "net"},
	"tracer_arrows": {"sunder": 3.0, "color": [1.0, 0.9, 0.4], "name": "tracer"},
}


func equipped_arrow() -> String:
	## The special arrow your next bow / crossbow shot will use ("" = plain).
	if not weapon_class() in ["shortbow", "longbow", "crossbow"]:
		return ""
	var a = inventory.slots[SLOT_AMMO]
	return String(a["id"]) if a != null else ""


func fire_arrow(t: Creature, mult: float) -> void:
	## A ranged basic attack: a real arrow (or stone) that can miss if the target moves.
	## Guns: "pellets" + "spread" (shotgun), "spin" (minigun spins up), "flame" (a burning cone, no projectile).
	var wd := weapon_def()
	_last_shot_t = Game.time
	if wd.get("spin", false):
		_spin = minf(SPIN_MAX, _spin + float(wd.get("spin_rate", 0.12)) * (kit.spin_mult() if kit != null else 1.0))
	if wd.has("machine") and kit != null and kit.machine_attack(t, mult):
		face_toward(t.global_position)
		return
	if wd.get("flame", false):
		_flame_cone(t, mult)
		return
	var pellets := int(wd.get("pellets", 1)) + (kit.extra_pellets() if kit != null else 0)
	var shots := pellets * (kit.shot_mult() if kit != null else 1)
	var spread := deg_to_rad(float(wd.get("spread", 14.0 if shots > 1 else 0.0)))
	var each := mult * float(wd.get("pellet_mult", 1.0)) if pellets > 1 else mult
	for k in shots:
		var off := 0.0
		if shots > 1:
			off = lerpf(-spread, spread, float(k) / float(shots - 1)) + randf_range(-0.03, 0.03)
		_fire_one(t, each, off, k == 0)


func _flame_cone(t: Creature, mult: float) -> void:
	var dir := (t.global_position - global_position).normalized()
	face_toward(t.global_position)
	var r := reach() + radius   # as far as you attack from (in_reach counts your own size too)
	Effect.arc(global_position, dir, r, 28.0, Color(1.0, 0.55, 0.15))
	for e in Skills.in_arc(global_position, dir, r, 28.0, team):
		_basic_hit(e, true, mult)
		if is_instance_valid(e) and not e.dead:
			e.poison(attack_damage() * 0.3 + 1.0, 3.0)


func _fire_one(t: Creature, mult: float, off: float, first: bool) -> void:
	var wd := weapon_def()
	var arrow := equipped_arrow() if first else ""
	var fx: Dictionary = ARROW_FX.get(arrow, {})
	if arrow != "" and not (skills_owned.has("qv_spare") and randf() < 0.3):
		use_ammo(arrow)
	var dir := (t.global_position - global_position).normalized().rotated(off)
	face_toward(t.global_position)
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = String(wd.get("style", "arrow"))
	pr.position = global_position + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * float(wd.get("proj_speed", 500.0)) * arrow_speed_mult()
	pr.max_range = reach() + 40.0
	pr.hit_radius = 5.0
	pr.weapon_class = weapon_class()
	pr.pierce = (weapon_class() == "longbow" and skills_owned.has("lb_pierce")) or (kit != null and kit.basic_pierce())
	var bounce := (weapon_class() == "shortbow" and skills_owned.has("sb_ricochet") and randf() < 0.25) or (weapon_class() == "sling" and skills_owned.has("sl_bounce")) \
		or (kit != null and kit.basic_bounce())
	if wd.has("color"):   # magic bolts
		pr.color = Color(wd.color[0], wd.color[1], wd.color[2])
	if not fx.is_empty():
		pr.color = Color(fx.color[0], fx.color[1], fx.color[2])
		pr.style = "orb"
		pr.hit_radius = 4.0
	pr.on_hit = func(cr: Creature):
		if not cr is Creature or cr.team == team:
			return
		_basic_hit(cr, true, mult)
		if not fx.is_empty() and is_instance_valid(cr):
			_arrow_effect(cr, fx)
		if bounce and is_instance_valid(cr):
			var nxt: Creature = null
			var bd := 160.0
			for e in Skills._enemies(team):
				if e != cr and e.global_position.distance_to(cr.global_position) < bd:
					bd = e.global_position.distance_to(cr.global_position)
					nxt = e
			if nxt != null:
				nxt.take_damage(attack_damage() * 0.6, self)
				Effect.lane(cr.global_position, (nxt.global_position - cr.global_position).normalized(), bd, 3.0, Color(1, 1, 0.8))
	Game.world.overlay.add_child(pr)


func _arrow_effect(t: Creature, fx: Dictionary) -> void:
	var col := Color(fx.color[0], fx.color[1], fx.color[2])
	var potent := 1.3 if skills_owned.has("qv_potent") else 1.0
	var hits: Array = [t]
	if fx.has("explode"):
		Effect.burst(t.global_position, col, float(fx.explode))
		hits = Skills.in_circle(t.global_position, float(fx.explode), team)
		for e in hits:
			if e != t:
				e.take_damage(attack_damage() * 0.4, self)
	for e in hits:
		if not is_instance_valid(e) or e.dead:
			continue
		if fx.has("bleed"):
			e.poison(attack_damage() * 0.2 + 1.0, float(fx.bleed) * potent)
		if fx.has("poison"):
			e.poison(attack_damage() * 0.3 + 1.0, float(fx.poison) * potent)
		if fx.has("slow"):
			e.add_status("slow", float(fx.slow) * potent)
		if fx.has("root") and randf() < float(fx.get("root_chance", 1.0)):
			e.add_status("root", float(fx.root) * potent)
		if fx.has("sunder"):
			e.add_status("sunder", float(fx.sunder) * potent)


func _basic_hit(t: Creature, ranged: bool = false, mult: float = 1.0) -> void:
	var prev := CombatLog.push(CombatLog.source if CombatLog.source != "" else "Basic attack", self)
	_basic_hit_impl(t, ranged, mult)
	CombatLog.pop(prev)


func _basic_hit_impl(t: Creature, ranged: bool = false, mult: float = 1.0) -> void:
	if has_status("blind") and randf() < 0.5:   # blinded (Mirage Snare): half your attacks miss
		Game.float_text(t.global_position + Vector2(0, -30), "miss", Color(0.8, 0.7, 1))
		return
	var cls := weapon_class()
	var dmg := attack_damage() * randf_range(0.8, 1.2) * situational_mult(t) + bonus_flat()
	dmg *= mult
	if kit != null:
		dmg *= kit.basic_mult(t)
	if stances.has("eagle_eye"):
		dmg *= 1.25
	if cls == "dagger" and skills_owned.has("dagger_crit") and is_behind(t):
		dmg *= 2.0
	_retaliation = false
	var targets: Array = [t]
	if _avatar_t > 0.0:  # Crimson Avatar: hit everything in front
		targets = Skills.in_arc(global_position, (t.global_position - global_position).normalized(), reach() + 20.0, 60.0, team)
		if not t in targets:
			targets.append(t)
	var wd := weapon_def()
	var crit := randf() < float(wd.get("crit", 0.0)) + (kit.crit_bonus() if kit != null else 0.0)
	if crit:
		dmg *= 2.0
		Game.float_text(t.global_position + Vector2(0, -46), "CRIT!", Color(1, 0.85, 0.3))
	elif cls == "longbow" and skills_owned.has("lb_weakspot") and randf() < 0.15:
		crit = true
		dmg *= 2.5
		Game.float_text(t.global_position + Vector2(0, -46), "WEAK SPOT!", Color(1, 0.85, 0.3))
	for tt in targets:
		var dd := dmg
		if tt is Enemy and tt.def.get("undead", false):
			dd *= 1.0 + float(wd.get("undead_bane", 0.0))
		if tt.hp < tt.max_hp * 0.3:
			dd *= 1.0 + float(wd.get("execute", 0.0))
		tt.take_damage(dd, self, not ranged)
		on_dealt_damage(tt, dd, cls)
		if is_instance_valid(tt) and not tt.dead and randf() < float(wd.get("poison_chance", 0.0)) + gear_stat("poison_touch"):
			tt.poison(attack_damage() * 0.3, 4.0)
	var heal_k := float(wd.get("heal_on_hit", 0.0)) + float(wd.get("lifesteal", 0.0))
	if heal_k > 0.0:
		heal_quiet(dmg * heal_k)
	if is_instance_valid(t) and not t.dead:
		if randf() < float(wd.get("bleed_chance", 0.0)):
			t.poison(attack_damage() * 0.2, 4.0)
		if randf() < float(wd.get("stun_chance", 0.0)):
			t.add_status("stun", 0.8)
		if randf() < float(wd.get("slow_chance", 0.0)):
			t.add_status("slow", 1.5)
	Effect.burst(t.global_position + Vector2(0, -10), Color(1, 1, 1), 10.0)
	if cls == "sword" and skills_owned.has("sword_flow"):
		_flow = mini(_flow + 1, 4)
	_bolt_count += 1
	if (has_milestone("star_bolt") and _bolt_count % 4 == 0) or _starbound_t > 0.0:
		_star_bolt(t)
	if not is_instance_valid(t) or t.dead:
		return
	if _coat_poison_t > 0.0 or _starbound_t > 0.0:
		t.poison(3.0 + level * 0.4, 4.0)
	if has_milestone("bleeding_edge") or _bloodlet_t > 0.0:
		t.poison(attack_damage() * 0.15, 3.0)
	if cls == "sword" and skills_owned.has("sword_bleed") and randf() < 0.25:
		t.poison(attack_damage() * 0.2, 4.0)
	if cls == "axe" and skills_owned.has("axe_rend"):
		t.poison(attack_damage() * 0.15, 3.0)
	if cls == "club" and skills_owned.has("club_concuss") and randf() < 0.15:
		t.add_status("stun", 0.8)
	if has_shield() and has_milestone("shield_slam") and randf() < 0.2:
		t.add_status("stun", 0.6)
	if cls == "knife" and skills_owned.has("kn_bleed") and randf() < 0.25:
		t.poison(attack_damage() * 0.2, 4.0)
	if cls == "crossbow" and skills_owned.has("cb_stun") and randf() < 0.15:
		t.add_status("stun", 0.6)
	if cls == "crossbow" and skills_owned.has("cb_pen"):
		t.add_status("sunder", 1.5)
	if cls == "sling" and skills_owned.has("sl_daze"):
		t.add_status("slow", 0.6)
	if cls == "sling" and skills_owned.has("sl_heavy") and randf() < 0.1:
		t.add_status("stun", 0.8)
	if kit != null:
		kit.on_basic_hit(t, crit)
		if not is_instance_valid(t) or t.dead:
			return
	if cls == "spear" and skills_owned.has("spear_push"):
		t.force_move((t.global_position - global_position).normalized() * 160.0, 0.12)
	if cls == "axe" and skills_owned.has("axe_cleave"):
		for e in Skills.in_circle(t.global_position, 50.0, team):
			if e != t:
				e.take_damage(dmg * 0.5, self, true)
				break
	if _starbound_t > 0.0:
		for c in companions.values():
			if is_instance_valid(c) and not c.dead:
				t.take_damage(c.damage() * 0.5, c)


func _star_bolt(t: Creature) -> void:
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = "orb"
	pr.color = Color(0.75, 0.82, 1.0)
	var dir := (t.global_position - global_position).normalized()
	pr.position = global_position + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * 460.0
	pr.max_range = 300.0
	pr.damage = attack_damage() * 0.6
	pr.hit_radius = 5.0
	if has_milestone("gravity_well"):
		pr.effect = {"slow": 1.2}
	Game.world.overlay.add_child(pr)


func on_dealt_damage(e: Creature, dmg: float, cls: String) -> void:
	_since_combat = 0.0
	_riposte = false
	gain_weapon_xp(cls if cls != "" else weapon_class(), dmg * 0.5)
	var ls := order_minor("lifesteal") + gear_stat("lifesteal")
	if has_milestone("thirst"):
		ls += 0.05 + 0.10 * (1.0 - hp / max_hp)
	if _bloodlet_t > 0.0:
		ls *= 2.0
	if _avatar_t > 0.0:
		ls += 0.39
	if ls > 0.0:
		heal_quiet(dmg * ls)
	if e != _pound_target:
		_pound_target = e
		_pound = 0
	else:
		_pound = mini(_pound + 1, 4)


func on_kill(e: Enemy, xp_gain: int) -> void:
	gain_xp(xp_gain)
	if kit != null:
		kit.on_kill(e)
	if has_milestone("feast"):
		heal(max_hp * 0.06)
	if has_milestone("blood_moon"):
		var pool := BloodPool.new()
		pool.position = e.global_position
		Game.world.floor_items.add_child(pool)
	if has_milestone("transfusion"):
		var now := Game.time
		var refund := 0.0
		for b in _blood_spent:
			if now - float(b[0]) < 10.0:
				refund += float(b[1]) * 0.5
		_blood_spent.clear()
		if refund > 0.0:
			heal(refund)


# ================================================================ skills
func cast(i: int, aim: Variant = null) -> bool:
	if _net("cast", [i, aim if aim != null else get_global_mouse_position()]):
		return true
	var m: Vector2 = aim if aim != null else aim_pos()
	if has_status("frozen") or (kit != null and kit.frozen()):
		return false
	if has_status("blind"):
		msg("You're blinded: you can't use skills!", Color(0.85, 0.6, 1))
		return false
	if i == 3:
		return cast_ultimate(m)
	var id := loadout[i]
	if id == "" or not Skills.DEFS.has(id):
		return false
	var d: Dictionary = Skills.ranked(id, skill_rank(id))
	if not skills_owned.has(id):
		return false
	if not holds_class(d.class):
		Game.message("%s needs a %s." % [d.name, Skills.CLASS_NAMES[d.class].to_lower()], Color(1, 0.7, 0.5))
		return false
	if cooldowns[i] > 0.0:
		if not _blood_price_skip(d.name):
			Game.message("%s is on cooldown." % d.name, Color(0.8, 0.8, 1))
			return false
	if d.has("ammo") and ammo_count(String(d.ammo)) <= 0:
		Game.message("No %s left - craft more at a workbench." % Items.name_of(String(d.ammo)), Color(1, 0.7, 0.5))
		return false
	_action = {}
	var cast_from := global_position
	if not Skills.execute(self, id, m):
		_blood_paid = false
		return false
	if d.has("ammo") and not (skills_owned.has("qv_spare") and randf() < 0.3):
		use_ammo(String(d.ammo))
	if d.get("move", false) and kit != null:
		kit.on_move_skill(cast_from)
	_blood_paid = false
	cooldowns[i] = float(d.cd) * maxf(0.4, 1.0 - order_minor("cdr") - gear_stat("cdr")) * (kit.cd_mult() if kit != null else 1.0)
	if kit != null:
		kit.on_skill_cast(id, m)
	if id == "wall_breaker" and skills_owned.has("club_demolish"):
		cooldowns[i] *= 0.6
	if id == "block" and skills_owned.has("shield_quick"):
		cooldowns[i] *= 0.6
	if id == "block" and has_milestone("shield_mastery"):
		stances["block"] = float(stances.get("block", 0.0)) + 1.0
	if id in MOVE_SKILLS and has_milestone("starlight_step"):
		_starlight_trail()
	gain_weapon_xp(d.class, 6.0)
	return true


func _apply_cheats() -> void:
	if remote:   # cheats are for the local player only
		return
	var ch := Game.cheats
	if _flying and not ch.get("fly", false):
		_flying = false
		if _vault_t <= 0.0:
			collision_mask = 1
	if ch.is_empty():
		return
	if ch.get("god", false):
		hp = max_hp
		food = maxf(food, MAX_FOOD * 0.5)
	if ch.get("no_cd", false):
		for i in cooldowns.size():
			cooldowns[i] = 0.0
		_ult_cd = 0.0
		item_cd.clear()
		_blood_debt = 0
	if ch.get("fly", false):
		_flying = true
		collision_mask = 0


func move_to(p: Vector2) -> bool:
	if Game.cheats.get("fly", false) and not remote:  # straight line through anything
		_waypoints = [p]
		_stuck_t = 0.0
		return true
	if own_doors.is_empty():
		return super(p)
	Game.world.pass_doors = own_doors   # a bot walks through its own doors (it opens them on the way)
	var ok := super(p)
	Game.world.pass_doors = []
	return ok


func blood_price_cost() -> float:
	## 10% max health, +5% for each use in a row (the debt fades one step every 8s).
	return max_hp * (0.10 + 0.05 * _blood_debt)


func _blood_price_skip(skill_name: String) -> bool:
	## Blood Price: skip a cooldown by paying health. Can't be used below 40% health,
	## and gets pricier with every use in a row — no spamming yourself to death.
	if not has_milestone("blood_price"):
		return false
	var cost := blood_price_cost()
	if hp - cost < max_hp * 0.4:
		Game.message("Too weak to pay the Blood Price.", Color(0.9, 0.4, 0.4))
		return false
	hp -= cost
	_blood_spent.append([Game.time, cost])
	_blood_debt += 1
	_blood_debt_t = 8.0
	_blood_paid = true
	Game.float_text(global_position + Vector2(0, -40), "-%d" % int(cost), Color(0.9, 0.2, 0.25))
	return true


func _starlight_trail() -> void:
	var from := global_position
	get_tree().create_timer(0.3).timeout.connect(func():
		var to := global_position
		var n := 6
		for k in n + 1:
			var at := from.lerp(to, float(k) / n)
			Effect.burst(at, Color(0.8, 0.85, 1.0), 12.0)
			for e in Skills.in_circle(at, 18.0, team):
				e.take_damage(attack_damage() * 0.5, self))


func cast_ultimate(m: Vector2) -> bool:
	var prev := CombatLog.push("%s (R)" % String(current_ultimate().get("name", "Ultimate")), self)
	ult_power = MINI_POWER if current_ultimate().get("mini", false) else 1.0
	var ok := _cast_ultimate(m)
	ult_power = 1.0
	CombatLog.pop(prev)
	return ok


func _cast_ultimate(m: Vector2) -> bool:
	var u := current_ultimate()
	if u.is_empty():
		msg("No ultimate yet — reach 15 points in one of your sub-classes (Tab) for a mini version, 25 for the real one.", Color(0.8, 0.8, 1))
		return false
	if u.get("passive", false):
		msg("%s is passive: the monsters you kill rise as your undead (up to %d)." % [u.name, int(u.cap)], Orders.ORDERS.necromancer.color)
		return false
	if u.get("choose", false):
		msg("Choose your element first: Tab → Elemental Mage → Fire / Water / Air.", Orders.ORDERS.elemental.color)
		return false
	if _ult_cd > 0.0:
		Game.message("%s is on cooldown." % u.name, Color(0.8, 0.8, 1))
		return false
	var col: Color = Orders.ORDERS[u.order].color
	if element != "" and u.has("element_ult"):
		col = Orders.ELEMENT_COLORS[element]
	var dir := (m - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = facing
	face_toward(global_position + dir)
	if u.get("kit_ult", false):   # the Alien's ultimates live in AlienKit
		if kit == null or not kit.ultimate(String(u.id), m, dir):
			return false
	match String(u.id):
		"cyclone", "fairy_court", "wrath_sky_god", "trample", "nightmare_steed", "dragon_rider", "puppet_show", "mirage_snare", "phantom_titan", \
				"fireball", "meteor", "phoenix_form", "tidal_wave", "maelstrom", "deluge", "wind_blades", "thunderstorm", "hurricane", \
				"rewind", "time_bubble", "time_stop":
			if kit == null:
				return false
			kit.ultimate(String(u.id), m, dir)
		"rampart":
			var center := global_position + dir * 44.0
			var perp := dir.orthogonal()
			var half := 4 if ult_power >= 1.0 else 2   # 9 tiles for 26s (mini: 5 tiles for 13s)
			for k in range(-half, half + 1):
				Game.world.place_temp(Game.world.world_to_cell(center + perp * 32.0 * k), Defs.O_STONE_WALL, 26.0 * ult_power)
		"retribution":
			var dmg := attack_damage() * (3.0 + resolve / 10.0) * 1.3
			Effect.ring(global_position, col, 140.0, 0.5)
			for e in Skills.in_circle(global_position, 140.0, team):
				e.take_damage(dmg, self)
				if is_instance_valid(e) and not e.dead:
					e.add_status("stun", 2.5)
			resolve = 0.0
			_invuln_t = 3.9
		"citadel":
			_citadel_t = 18.0
			resolve = 100.0
		"bloodletting":
			var cost := hp * 0.1
			hp -= cost
			_blood_spent.append([Game.time, cost])
			_bloodlet_t = 13.0 * ult_power
		"exsanguinate":
			Effect.ring(global_position, col, 170.0, 0.5)
			var total := 0.0
			for e in Skills.in_circle(global_position, 170.0, team):
				var dmg: float = (e.max_hp - e.hp) * 0.52 + attack_damage() * 2.6
				e.take_damage(dmg, self)
				total += dmg
			heal(total)
		"crimson_avatar":
			_avatar_t = AVATAR_LEN
			_avatar_active = true
		"call_the_hunt":
			_hunt_t = 15.0 * ult_power
			var h = companions.get("hunter")
			var from: Node2D = h if h != null and is_instance_valid(h) and not h.dead else self   # no hunter: the volley comes from you
			for k in roundi(10 * ult_power):
				var t := nearest_enemy(from.global_position, 320.0)
				if t:
					var tref: WeakRef = weakref(t)
					get_tree().create_timer(0.12 * k).timeout.connect(func():
						var tt = tref.get_ref()
						if tt != null and not tt.dead:
							_star_bolt(tt))
		"starbound_blade":
			_starbound_t = 18.0
		"supernova":
			var at := global_position
			Effect.telegraph(at, col, 190.0, 1.0)
			get_tree().create_timer(1.0).timeout.connect(func():
				Effect.burst(at, Color(0.9, 0.92, 1.0), 190.0)
				for e in Skills.in_circle(at, 190.0, team):
					e.take_damage(attack_damage() * 10.0, self)
					if is_instance_valid(e) and not e.dead:
						e.add_status("stun", 3.0)
				for c in companions.values():
					if is_instance_valid(c):
						c.hp = c.max_hp)
	Effect.ring(global_position, col, 30.0, 0.5)
	Game.float_text(global_position + Vector2(0, -52), u.name + "!", col)
	_ult_cd = float(u.cd) * maxf(0.6, (1.0 - order_minor("cdr")) * (kit.cd_mult() if kit != null else 1.0))
	_blood_paid = false
	return true


func start_stance(id: String, t: float) -> void:
	stances[id] = t
	var col: Color = Skills.CLASS_COLORS[Skills.DEFS[id].class]
	Effect.ring(global_position, col, 22.0, 0.3)
	Game.float_text(global_position + Vector2(0, -44), Skills.DEFS[id].name, col)


func _companion_count() -> int:
	var n := 0
	for c in companions.values():
		if is_instance_valid(c) and not c.dead:
			n += 1
	return n


func _sync_companions() -> void:
	if net_proxy:   # the host summons them; we only see them
		return
	var map := {"hunter": "comp_hunter", "bear": "comp_bear", "serpent": "comp_serpent", "fairy": "fairy_familiar", "fairy2": "second_fairy"}
	for kind in map:
		var need := has_milestone(map[kind])
		var have = companions.get(kind)
		if not need and have != null and is_instance_valid(have):
			have.queue_free()
			companions.erase(kind)
		var c = companions.get(kind)
		if need and (c == null or not is_instance_valid(c)) and not _comp_respawn.has(kind):
			_summon(kind)


func _summon(kind: String) -> void:
	if dead:
		_comp_respawn[kind] = 3.0
		return
	var a := Ally.new()
	a.kind = kind
	a.owner_player = self
	a.permanent = true
	a.position = global_position + Vector2.from_angle(randf() * TAU) * 30.0
	Game.world.ysort.add_child(a)
	companions[kind] = a
	a.died_signal.connect(func():
		var back: float = {"hunter": 30.0, "bear": 45.0, "serpent": 40.0, "fairy": 30.0, "fairy2": 30.0}[kind]
		if has_milestone("twinkle"):
			back *= 0.5
			for e in Skills.in_circle(a.global_position, 60.0, team):
				e.take_damage(attack_damage(), self)
			Effect.burst(a.global_position, Color(0.85, 0.9, 1.0), 50.0)
		_comp_respawn[kind] = back)


func vault_to(land: Vector2) -> void:
	collision_mask = 0  # fly over walls, traps and creatures
	_vault_t = 0.35
	_vault_len = 0.35
	force_move((land - global_position) / 0.35, 0.35)
	_last_cell = cell()  # don't trigger anything we pass over


func vanish() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead and global_position.distance_to(e.global_position) < 260.0 and e.state != "idle":
			e.give_up(4.0)
	target = null


func _in_front(attacker: Creature, deg: float) -> bool:
	var to_att := (attacker.global_position - global_position).normalized()
	return absf(rad_to_deg(facing.angle_to(to_att))) <= deg


# ================================================================ actions / gathering
func _do_action(delta: float) -> void:
	var w := Game.world
	var c: Vector2i = _action.cell
	var center := w.cell_pos(c)
	if global_position.distance_to(center) > INTERACT_RANGE and World.dist(cell(), c) > 1:
		if not is_moving() and not move_to(center):
			Game.message("There is no way.", Color(1, 0.7, 0.5))
			_action = {}
		return
	stop()
	face_toward(center)
	match _action.type:
		"use":
			var o := Defs.obj(w.get_object(c))
			if o.has("use"):
				var cell_rect := Rect2(Vector2(c * World.TS), Vector2(World.TS, World.TS))
				if Defs.obj(int(o.use)).get("block", false) and w.creatures_overlapping(cell_rect):
					Game.message("Something is in the way.")
				else:
					w.set_object(c, int(o.use))
			_action = {}
		"cave":
			var o := Defs.obj(w.get_object(c))
			_action = {}
			if o.get("cave", "") == "enter":
				var p := w.cave_entry_point(c)
				if p != Vector2.INF:
					teleport(p)
					Game.message("You climb down into the darkness...", Color(0.8, 0.75, 0.6))
			elif o.get("cave", "") == "exit":
				teleport(w.cave_exit_point(c))
				Game.message("You climb back up into the open air.", Color(0.8, 0.9, 1.0))
		"dungeon":
			_action.t += delta
			if _action.t < _action.dur:
				return
			_action = {}
			_dungeon_use(c)
		"break_core":
			var mm = RaidMode.core_rules()
			if mm == null or not mm.can_break_core(self, c):
				_action = {}
				return
			mm.core_break_tick(self, delta)
			if not _action.is_empty():   # the core may have just broken (the action is over)
				_action.t = mm.core_break_t
		"ufo":
			_action = {}
			if not UfoEvent.start(c):
				msg("The UFO is already awake!", Color(0.6, 1.0, 0.8))
		"chest":
			_action = {}
			var got := w.open_chest(c)
			if got.is_empty():
				Game.message("It's empty.")
			for g in got:
				give_item(g[0], g[1])
		"man":
			_action = {}
			if DefenseManager.mannable(Defs.obj(w.get_object(c))) and DefenseManager.manned_by(c) == null:
				manning = c
				target = null
				msg("You take the %s: LEFT CLICK to fire where you aim, right click to leave." % Defs.obj(w.get_object(c)).name, Color(1, 0.85, 0.5))
			else:
				msg("Someone is already on it.", Color(1, 0.7, 0.5))
		"dismantle":
			var o := Defs.obj(w.get_object(c))
			if o.has("build"):
				w.set_object(c, 0)
				give_item(o.build, 1)
			_action = {}
		"harvest":
			if Defs.obj(w.get_object(c)).get("harvest", {}).is_empty():
				_action = {}
				return
			_action.t += delta
			if _action.t >= _action.dur:
				var od := Defs.obj(w.get_object(c))
				var name: String = od.name
				var hx: int = int(od.harvest.get("xp", 0))
				var nest: bool = od.get("nest", false)
				for g in w.harvest(c):
					var n: int = g[1]
					give_item(g[0], n)
				_action = {}
				if nest:
					Game.message("You destroyed the %s! Nothing will come back here." % name, Color(1, 0.85, 0.4))
					gain_xp(hx + w.level_at(c) * 6)
				else:
					Game.message("You gathered from the %s." % name)
					gain_xp(Player.harvest_xp(od, w.level_at(c)))


func _dungeon_use(c: Vector2i) -> void:
	var w := Game.world
	var oid := w.get_object(c)
	var o := Defs.obj(oid)
	var dg := w.layout.dungeon_at(c)
	if o.get("dungeon", "") == "enter":
		var d := w.layout.dungeon_for_entrance(c)
		if not d.is_empty() and remote:   # 2v2 guest: dungeons run for the island's owner only
			msg("In a 2v2, only the teammate whose computer runs this island can enter dungeons (for now).", Color(1, 0.7, 0.5))
		elif not d.is_empty():
			Game.dungeons.enter(d)
	elif o.get("dungeon", "") == "exit":
		if not dg.is_empty():
			Game.dungeons.leave(dg)
	elif o.has("locked"):
		if not inventory.remove("dungeon_key", 1):
			Game.message("Locked. You need a Rusty Key - they hide in this dungeon's chests.", Color(1, 0.75, 0.5))
			return
		var todo: Array[Vector2i] = [c]
		w.set_object(c, Defs.O_DOOR_UNLOCKED)
		while not todo.is_empty():
			var q: Vector2i = todo.pop_back()
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if w.get_object(q + dd) == Defs.O_LOCKED_DOOR:
					w.set_object(q + dd, Defs.O_DOOR_UNLOCKED)
					todo.append(q + dd)
		Game.message("The key turns with a groan. The door swings open.", Color(0.9, 0.85, 0.6))
	elif o.has("pit"):
		if dg.is_empty() or dg.vault.is_empty():
			return
		if not o.get("roped", false):
			if not inventory.remove("rope", 1):
				Game.message("A deep pit. You'd need a Rope to climb down.", Color(1, 0.75, 0.5))
				return
			w.set_object(c, Defs.O_PIT_ROPED)
			Game.message("You tie the rope and climb down...", Color(0.85, 0.8, 0.6))
		teleport(w.cell_pos(dg.vault.rope + Vector2i(0, 1)), true)
	elif o.has("rope_up"):
		if dg.is_empty() or dg.vault.is_empty():
			return
		var pit: Vector2i = dg.vault.pit
		for dd in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if w.is_walkable_static(pit + dd):
				teleport(w.cell_pos(pit + dd), true)
				break
		Game.message("You climb back up the rope.", Color(0.85, 0.8, 0.6))
	elif o.has("shrine"):
		var blessings := [["strength", 0.25, "Blessing of Might: +25% damage"], ["stoneskin", 8.0, "Blessing of Stone: +8 defense"],
			["speed", 0.2, "Blessing of Wind: +20% speed"], ["learning", 0.5, "Blessing of Wisdom: +50% weapon XP"]]
		var b: Array = blessings[randi() % blessings.size()]
		potions[b[0]] = [float(b[1]), 240.0]
		heal(max_hp)
		w.set_object(c, Defs.O_SHRINE_USED)
		Effect.ring(global_position, Color(0.6, 0.9, 1), 50.0, 0.7)
		Game.message("The shrine glows. %s for 4 minutes, and your wounds close." % b[2], Color(0.6, 0.9, 1))
	elif o.has("coffin"):
		w.set_object(c, Defs.O_COFFIN_OPEN)
		var r := randf()
		if r < 0.35 and not dg.is_empty():
			var e := Enemy.new()
			e.kind = "skeleton_warrior" if randf() < 0.6 else "ghoul"
			e.level = int(dg.level)
			e.position = w.cell_pos(c) + Vector2(0, 26)
			e.home = e.position
			e.dungeon_id = int(dg.id)
			w.ysort.add_child(e)
			e.add_to_group("dungeon_%d" % dg.id)
			e.engage()
			Game.message("Something climbs out of the sarcophagus!", Color(1, 0.5, 0.4))
		elif r < 0.85:
			var got := Dungeons.roll_chest("normal")
			for g in got:
				give_item(g[0], g[1])
			Game.message("You pry it open and find grave goods.", Color(0.9, 0.85, 0.6))
		else:
			Game.message("Only dust.", Color(0.75, 0.75, 0.75))


# ================================================================ 1v1 networking
func export_state() -> Dictionary:
	## Everything that makes your character yours (sent to the host when staging starts).
	return {"char_class": char_class, "level": level, "xp": xp, "slots": inventory.slots.duplicate(true),
		"skills": skills_owned.keys(), "ranks": skill_ranks.duplicate(), "orders": orders.duplicate(),
		"wlevel": weapon_level.duplicate(), "wxp": weapon_xp.duplicate(), "loadout": Array(loadout), "food": food,
		"selected": selected, "look": look_order, "element": element}


func import_state(st: Dictionary) -> void:
	if String(st.char_class) != char_class:
		become_class(String(st.char_class))
	level = int(st.level)
	xp = int(st.xp)
	inventory.slots = (st.slots as Array).duplicate(true)
	skills_owned.clear()
	for id in st.skills:
		skills_owned[id] = true
	skill_ranks = (st.ranks as Dictionary).duplicate()
	orders = (st.orders as Dictionary).duplicate()
	element = String(st.get("element", ""))
	weapon_level = (st.wlevel as Dictionary).duplicate()
	weapon_xp = (st.wxp as Dictionary).duplicate()
	var lo: Array[String] = []
	for x in st.loadout:
		lo.append(String(x))
	loadout = lo
	food = float(st.food)
	_apply_level_stats()
	update_look()
	_sync_companions()
	inventory.changed.emit()


func export_live() -> Dictionary:
	## The fast-changing bits, 15 times a second (host -> raider's screen).
	return {"hp": hp, "max_hp": max_hp, "barrier": barrier, "dead": dead,
		"respawn": _respawn_t, "cd": Array(cooldowns), "ult_cd": _ult_cd, "status": status.duplicate(),
		"stances": stances.duplicate(), "selected": selected, "mounted": kit.mounted if kit else false,
		"fx": active_effects(), "spd": speed * move_mult(), "busy": target != null or struct_target != NO_CELL or not _action.is_empty()}


func apply_net_state(st: Dictionary) -> void:
	## Raider's screen: copy what the host says about us (the HUD reads these).
	if st.has("slots"):
		import_state(st)
		selected = int(st.get("selected", -1))
		return
	hp = float(st.hp)
	max_hp = float(st.max_hp)
	barrier = float(st.barrier)
	if bool(st.dead) != dead:
		dead = bool(st.dead)
		visible = not dead
	_respawn_t = float(st.respawn)
	var cds: Array = st.cd
	for i in mini(cds.size(), cooldowns.size()):
		cooldowns[i] = float(cds[i])
	_ult_cd = float(st.ult_cd)
	if Game.net and Game.net.view:
		Game.net.view.self_speed = float(st.get("spd", 125.0))
		Game.net.view.self_busy = bool(st.get("busy", false))
	status = st.status
	stances = st.stances
	selected = int(st.selected)
	_net_fx = st.get("fx", [])


func _net(method: String, args: Array = []) -> bool:
	## Raider's screen: send this action to the host instead of doing it here.
	if net_proxy and Game.net:
		Game.net.send_input(method, args)
		return true
	return false


func attack_id(id: int) -> void:
	## 1v1: the raider clicked a creature on their screen; attack exactly that one.
	var o = instance_from_id(id)
	if o == null or not is_instance_valid(o) or not o is Creature or o == self or o.dead or o.team == team:
		return
	target = o
	struct_target = NO_CELL
	_action = {}
	_windup = -1.0
	_amove_point = null


static func harvest_xp(od: Dictionary, zone_level: int) -> int:
	## Gathering gives xp: longer jobs give more, ores and gems 2.5x, a little more in harder areas.
	var h: Dictionary = od.get("harvest", {})
	var xp := float(h.get("time", 1.0)) * 2.0
	for dr in h.get("drops", []):
		var id: String = dr[0]
		if id.ends_with("_ore") or id in ["gem", "coal", "obsidian", "fire_crystal"]:
			xp *= 2.5
			break
	xp += zone_level / 5.0
	return maxi(1, roundi(xp))


func hire_merc(kind: String, for_raid: bool) -> Ally:
	## A mercenary that follows you: 3 minutes in single player, the whole raid in a 1v1.
	var a := Ally.new()
	a.kind = kind
	a.owner_player = self
	a.permanent = for_raid
	a.life = 180.0
	a.position = global_position + Vector2.from_angle(randf() * TAU) * 30.0
	Game.world.ysort.add_child(a)
	if not for_raid:
		msg("%s joins you for 3 minutes." % Ally.KINDS[kind].name, Color(1, 0.85, 0.5))
	return a


static func is_potion(d: Dictionary) -> bool:
	## Drinkables for C: healing potions, buff potions, tonics, elixirs (not food).
	return not d.has("food") and (d.has("heal") or d.has("potion") or d.get("elixir", false) or d.has("buff"))


func drink_all_potions() -> void:
	## C: drink one of every kind of potion in your backpack at once.
	if _net("drink_all_potions"):
		return
	var ids: Array[String] = []
	for i in inventory.bag_indices():
		var s = inventory.slots[i]
		if s != null and is_potion(Items.get_def(s["id"])) and not String(s["id"]) in ids:
			ids.append(String(s["id"]))
	if ids.is_empty():
		msg("No potions in your backpack.", Color(1, 0.7, 0.5))
		return
	for id in ids:
		for i in inventory.bag_indices():
			var s = inventory.slots[i]
			if s != null and s["id"] == id:
				use_slot(i)
				break
	msg("Drank %d potion%s: %s" % [ids.size(), "" if ids.size() == 1 else "s", ", ".join(ids.map(func(x): return Items.name_of(x)))], Color(0.8, 1, 0.9))


func quick_potion() -> void:
	## G: drink the healing potion that best fits how much health you're missing.
	if _net("quick_potion"):
		return
	var missing := max_hp - hp
	var best := -1
	var best_score := 1e12
	for i in inventory.bag_indices():
		var s = inventory.slots[i]
		if s == null:
			continue
		var d := Items.get_def(s["id"])
		var heal := -1.0
		if d.has("heal"):
			heal = float(d.heal)
		elif d.get("elixir", false):
			heal = max_hp
		elif d.has("buff") and d.buff.has("regen"):
			heal = float(d.buff.regen) * float(d.buff.get("time", 10))
		if heal <= 0.0:
			continue
		# smallest potion that covers what's missing; otherwise the biggest one
		var score := heal - missing if heal >= missing else 1e6 + (missing - heal)
		if d.get("elixir", false) and (has_status("root") or has_status("stun") or _poison_t > 0.0):
			score = -1.0   # elixir also cleanses: worth it when you're rooted / stunned / poisoned
		if score < best_score:
			best_score = score
			best = i
	if best < 0:
		msg("No healing potions! Craft some at an alchemy table.", Color(1, 0.7, 0.5))
		return
	if missing < 1.0 and not has_status("root") and not has_status("stun"):
		msg("You're already at full health.", Color(0.8, 0.9, 1))
		return
	use_slot(best)
	stop()
	target = null
	struct_target = NO_CELL
	_action = {}
	_amove_point = null
	amove_armed = false


func cancel_all() -> void:
	leave_machine()
	amove_armed = false
	selected = -1
	target = null
	_action = {}


func toggle_mount() -> void:
	if kit != null:
		kit.toggle_mount()


func jump(m: Vector2) -> void:
	if kit != null:
		kit.jump(m)


func craft_recipe(idx: int) -> void:
	if idx >= 0 and idx < Items.recipes.size() and Game.hud:
		Game.hud.craft(Items.recipes[idx], self)


func aim_pos() -> Vector2:
	return net_aim if remote else get_global_mouse_position()


func msg(text: String, col: Color = Color(1, 1, 1)) -> void:
	## A message for this player (in a 1v1 the raider's messages go to their own screen).
	if remote and Game.net:
		Game.net.send_message(peer_id, text, col)
	elif not remote:
		Game.message(text, col)


func _pickup() -> void:
	for d in Game.world.floor_items.get_children():
		if d is ItemDrop and not d.is_queued_for_deletion() and global_position.distance_to(d.position) <= PICKUP_RANGE:
			var left := inventory.add(d.item_id, d.count)
			if left < d.count:
				Game.message("Picked up %d %s" % [d.count - left, Items.name_of(d.item_id)])
			if left > 0:
				d.count = left
			else:
				d.queue_free()


func give_item(id: String, n: int) -> void:
	var left := inventory.add(id, n)
	Game.message("+%d %s" % [n - left, Items.name_of(id)], Color(0.8, 1, 0.8))
	if left > 0:
		Game.world.spawn_drop(cell(), id, left)


func _give(id: String, n: int) -> void:
	give_item(id, n)


func _survival(delta: float) -> void:
	food = maxf(0.0, food - delta)
	_regen_t += delta
	if _regen_t >= 2.0:
		_regen_t = 0.0
		if food > 0.0 and hp < max_hp:
			var armor_regen := 0.0
			for g in _gear():
				armor_regen += float(g.get("regen", 0.0))
			hp = minf(max_hp, hp + 2.0 + armor_regen * 2.0)
		elif food <= 0.0:
			take_damage(1.0)
			if randf() < 0.2:
				Game.message("You are starving!", Color(1, 0.4, 0.4))


# ================================================================ input
func _unhandled_input(event: InputEvent) -> void:
	if remote:
		return
	if net_proxy:
		_proxy_input(event)
		return
	if Game.creative:
		if event.is_action_pressed("creative_panel"):
			Game.hud.creative.toggle()
			return
		if event.is_action_pressed("creative_teleport") and not dead:
			teleport(aim_pos())
			return
	if dead:
		return
	if kit != null and event.is_action_pressed("mount"):
		kit.toggle_mount()
		return
	if kit != null and event.is_action_pressed("jump"):
		kit.jump(aim_pos())
		return
	for i in 4:
		if event.is_action_pressed("ability_%d" % i):
			cast(i)
			return
	if event.is_action_pressed("attack_move"):
		amove_armed = true
		return
	if event.is_action_pressed("stop"):
		stop()
		target = null
		_action = {}
		_amove_point = null
		amove_armed = false
		return
	if event.is_action_pressed("cancel"):
		leave_machine()
		amove_armed = false
		selected = -1
		target = null
		_action = {}
		return
	if event is InputEventMouseButton and event.pressed:
		var m := aim_pos()
		if event.button_index == MOUSE_BUTTON_LEFT:
			if amove_armed:
				attack_move(m)
			else:
				left_click(m)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			amove_armed = false
			right_click(m, event.shift_pressed)


func _proxy_input(event: InputEvent) -> void:
	## Raider's screen: turn keys and clicks into commands for the host.
	if dead:
		return
	var m := get_global_mouse_position()
	if event.is_action_pressed("mount"):
		_net("toggle_mount")
	elif event.is_action_pressed("jump"):
		_net("jump", [m])
	elif event.is_action_pressed("attack_move"):
		amove_armed = true
	elif event.is_action_pressed("stop"):
		amove_armed = false
		_net("stop_all")
	elif event.is_action_pressed("cancel"):
		amove_armed = false
		_net("cancel_all")
	else:
		for i in 4:
			if event.is_action_pressed("ability_%d" % i):
				_net("cast", [i, m])
				return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if amove_armed:
					amove_armed = false
					_net("attack_move", [m])
				else:
					_net("left_click", [m])
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				amove_armed = false
				var pup_id: int = Game.net.view.puppet_at(m) if Game.net and Game.net.view else 0
				if pup_id != 0:   # clicked a creature on our screen: attack that exact one
					Effect.click_marker(m, true)
					_net("attack_id", [pup_id])
					Game.net.view.stop_prediction()
				else:
					Effect.click_marker(m, false)
					_net("right_click", [m, event.shift_pressed])
					if Game.net and Game.net.view:
						Game.net.view.predict_move(m)


func nearest_enemy(p: Vector2, max_dist: float) -> Creature:
	## Monsters, and in a 1v1 the other player and their allies.
	var best: Creature = null
	var bd := max_dist
	for e in Skills._enemies(team):
		var d: float = p.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best


func attack_move(m: Vector2) -> void:
	if _net("attack_move", [m]):
		return
	amove_armed = false
	_action = {}
	_windup = -1.0
	var e := nearest_enemy(m, AMOVE_PICK_RADIUS)
	if e != null:
		target = e
		_amove_point = null
		Effect.click_marker(e.global_position, true)
	else:
		target = null
		_amove_point = m
		Effect.click_marker(m, true)
		move_to(m)


func swap_slots(a: int, b: int) -> void:
	## Swap (or merge) two backpack slots. The raider's screen sends it to the host during staging.
	if _net("swap_slots", [a, b]):
		return
	if a == b or a < 0 or b < 0 or a >= BAG or b >= BAG:
		return
	if remote and Game.match_mgr and Game.match_mgr.phase == "raid":
		return   # rearranging is for the staging, not mid-raid
	var sa = inventory.slots[a]
	var sb = inventory.slots[b]
	if sa != null and sb != null and sa["id"] == sb["id"] and Items.max_stack(sa["id"]) > 1:
		var room := Items.max_stack(sa["id"]) - int(sb["count"])
		var moved := mini(room, int(sa["count"]))
		sb["count"] = int(sb["count"]) + moved
		sa["count"] = int(sa["count"]) - moved
		inventory.slots[a] = sa if int(sa["count"]) > 0 else null
	else:
		inventory.slots[a] = sb
		inventory.slots[b] = sa
	inventory.changed.emit()


func select_item(i: int) -> void:
	if _net("select_item", [i]):
		return
	## Right click in the backpack: use it, or (for buildings / traps) select it to place.
	var s = inventory.slots[i]
	if s != null:
		var d := Items.get_def(s["id"])
		if d.has("food") or d.has("heal") or d.has("buff") or d.has("use"):
			use_slot(i)
			return
		if d.has("place") or d.has("floor") or d.has("throw") or d.has("gear"):
			selected = -1 if selected == i else i
			if selected >= 0:
				Game.message("%s selected: left click to place it, Esc to stop." % Items.name_of(s["id"]), Color(0.9, 0.9, 0.7))
			return
	selected = -1


func use_slot(i: int) -> void:
	if _net("use_slot", [i]):
		return
	var s = inventory.slots[i]
	if s == null:
		return
	var d := Items.get_def(s["id"])
	if i == SLOT_AMMO:   # right click the equipped arrows: put them back
		inventory.slots[SLOT_AMMO] = null
		inventory.add(s["id"], s["count"])
		Game.message("Back to plain arrows.", Color(0.85, 0.85, 0.9))
		return
	if d.has("ammo"):
		var old = inventory.slots[SLOT_AMMO]
		inventory.slots[SLOT_AMMO] = s
		inventory.slots[i] = null
		if old != null:
			inventory.add(old["id"], old["count"])
		inventory.changed.emit()
		Game.message("%s equipped: your bow and crossbow shots use them." % Items.name_of(s["id"]), Color(1, 0.8, 0.5))
		return
	if d.has("potion"):
		var pt: Dictionary = d.potion
		for k in pt:
			if k != "time":
				potions[k] = [float(pt[k]), float(pt.time)]
		inventory.take_from_slot(i)
		Game.float_text(global_position + Vector2(0, -40), Items.name_of(s["id"]), Color(0.8, 1, 0.9))
		return
	if (d.has("elixir") or (d.has("heal") and not d.has("food"))) and _heal_cd > 0.0:
		msg("Healing potions are on cooldown (%.1fs)." % _heal_cd, Color(0.8, 0.9, 1))
		return
	if d.has("elixir"):
		_heal_cd = HEAL_POTION_CD
		hp = max_hp
		status.clear()
		_poison_t = 0.0
		inventory.take_from_slot(i)
		Effect.ring(global_position, Color(1, 0.75, 0.95), 30.0, 0.5)
		Game.message("You feel completely renewed.", Color(1, 0.8, 0.95))
		return
	if d.has("throw") or d.has("gear"):
		select_item(i)
		return
	if d.has("food"):
		if food >= MAX_FOOD - 30.0 and not d.has("buff"):
			Game.message("You are full.")
			return
		food = minf(MAX_FOOD, food + float(d.food))
		inventory.take_from_slot(i)
		Game.message("Munch.")
		if d.has("buff"):
			regen_buff(float(d.buff.regen), float(d.buff.time))
	elif d.has("buff"):
		regen_buff(float(d.buff.regen), float(d.buff.time))
		inventory.take_from_slot(i)
	elif d.has("merc"):
		if Game.in_match() and match_role() == "defender":
			msg("In a match only the attackers can hire mercenaries.", Color(1, 0.7, 0.5))
			return
		if Game.in_match() and match_role() == "attacker":
			msg("Keep it in your backpack: your mercenaries join you when the raid starts.", Color(1, 0.85, 0.5))
			return
		inventory.take_from_slot(i)
		hire_merc(String(d.merc), false)
	elif d.get("use", "") == "scout":
		if item_cd.get("spyglass", 0.0) > 0.0:
			msg("Spyglass: %ds" % ceili(item_cd.spyglass), Color(0.8, 0.8, 1))
			return
		if not Game.in_match() or match_role() != "attacker" or Game.match_mgr.phase != "prep":
			msg("Use it in a 1v1, as the attacker, during prep: it scouts the defender's base.", Color(0.8, 0.85, 1))
			return
		item_cd["spyglass"] = 120.0
		Game.net.request_scout(peer_id if remote else 0)
		msg("You peer toward the defender's base...", Color(0.8, 0.9, 1))
	elif d.get("use", "") == "escape":
		var dg := Game.world.layout.dungeon_at(cell())
		if dg.is_empty():
			Game.message("The scroll only works inside a dungeon.", Color(1, 0.7, 0.5))
			return
		inventory.take_from_slot(i)
		Effect.ring(global_position, Color(0.8, 0.7, 1), 40.0, 0.6)
		Game.dungeons.leave(dg)
	elif d.has("use"):
		match String(d.use):
			"smoke":
				Effect.ring(global_position, Color(0.75, 0.75, 0.8), 220.0, 0.8)
				Effect.burst(global_position, Color(0.7, 0.7, 0.75), 60.0)
				for e in get_tree().get_nodes_in_group("enemies"):
					if not e.dead and global_position.distance_to(e.global_position) < 230.0 and e.state != "idle":
						e.give_up(4.0)
				target = null
				Game.message("Poof! They lost track of you.", Color(0.85, 0.85, 0.9))
			"coat_poison":
				_coat_poison_t = 40.0 * (2.0 if skills_owned.has("dagger_venom") else 1.0)
				Game.message("Your weapon drips with poison.", Color(0.7, 0.5, 1))
			"coat_slime":
				_coat_slime = 8 * (2 if skills_owned.has("dagger_venom") else 1)
				Game.message("Your armor is slippery: 25% dodge for a few hits.", Color(0.5, 1, 0.6))
		inventory.take_from_slot(i)
	elif d.has("heal"):
		heal(float(d.heal))
		if not d.has("food"):
			_heal_cd = HEAL_POTION_CD
		inventory.take_from_slot(i)
	elif d.has("ring"):
		var rs := SLOT_RING1 if inventory.slots[SLOT_RING1] == null else (SLOT_RING2 if inventory.slots[SLOT_RING2] == null else SLOT_RING1)
		_swap_into(i, rs)
	elif d.has("amulet"):
		_swap_into(i, SLOT_AMULET)
	elif d.has("shield") or d.has("quiver") or d.has("tome"):
		if weapon_def().get("two_handed", false):
			Game.message("Your %s needs both hands." % Items.name_of(inventory.slots[SLOT_WEAPON]["id"]), Color(1, 0.7, 0.5))
			return
		_swap_into(i, SLOT_OFFHAND)
	elif d.has("weapon") or d.has("armor") or d.has("boots"):
		var slot := SLOT_WEAPON if d.has("weapon") else (SLOT_BOOTS if d.has("boots") else SLOT_ARMOR)
		if slot == SLOT_WEAPON and d.get("two_handed", false) and inventory.slots[SLOT_OFFHAND] != null:
			var sh = inventory.slots[SLOT_OFFHAND]
			inventory.slots[SLOT_OFFHAND] = null
			if inventory.add(sh["id"], 1) > 0:
				Game.world.spawn_drop(cell(), sh["id"], 1)
			Game.message("Two hands needed: shield put away.")
		_swap_into(i, slot)


func _swap_into(i: int, slot: int) -> void:
	var s = inventory.slots[i]
	var old = inventory.slots[slot]
	inventory.slots[slot] = s
	inventory.slots[i] = old
	inventory.changed.emit()
	_flow = 0
	Game.message("Equipped %s." % Items.name_of(s["id"]))


func selected_build_item() -> Dictionary:
	if selected < 0:
		return {}
	var s = inventory.slots[selected]
	if s == null:
		selected = -1
		return {}
	var d := Items.get_def(s["id"])
	return d if d.has("place") or d.has("floor") else {}


func selected_use_item() -> Dictionary:
	if selected < 0 or inventory.slots[selected] == null:
		return {}
	var d := Items.get_def(inventory.slots[selected]["id"])
	return d if d.has("throw") or d.has("gear") else {}


func use_at(m: Vector2) -> bool:
	## Throw the readied throwable, or use the readied gear, at the clicked point.
	if selected < 0 or inventory.slots[selected] == null:
		return false
	var id: String = inventory.slots[selected]["id"]
	var d := Items.get_def(id)
	var dir := (m - global_position).normalized()
	if dir == Vector2.ZERO:
		return false
	if d.has("throw") and RaidMode.current != null and RaidMode.current.phase == "prep":
		msg("Not during the prep: wait for the raid to start.", Color(1, 0.6, 0.4))
		return false
	face_toward(m)
	if d.has("throw"):
		var t: Dictionary = d.throw
		var at := global_position + (m - global_position).limit_length(230.0)
		if t.get("dart", false):
			var pr := Projectile.new()
			pr.team = team
			pr.owner_creature = self
			pr.style = "arrow"
			pr.position = global_position + Vector2(0, -8) + dir * 10.0
			pr.vel = dir * 520.0
			pr.max_range = 260.0
			pr.damage = float(t.damage) * power()
			pr.hit_radius = 4.0
			pr.poison = _coat_poison_t > 0.0
			Game.world.overlay.add_child(pr)
		else:
			var r := float(t.radius)
			var dmg := float(t.damage) * power()
			var col := Color(1, 0.5, 0.2) if t.has("burn") else Color(0.6, 0.3, 0.9)
			Effect.telegraph(at, col, r, 0.4)
			var me := self
			get_tree().create_timer(0.4).timeout.connect(func():
				Effect.burst(at, col, r)
				for sc in Game.world.structures_in(at, r, me.team):   # bombs blow up enemy walls too
					Game.world.damage_structure(sc, float(t.siege) if t.has("siege") else dmg * (2.0 if t.has("burn") else 1.0), me)
				if t.has("burn"):   # fire clears spider webs
					var wc := Game.world.world_to_cell(at)
					for yy in range(-2, 3):
						for xx in range(-2, 3):
							if Game.world.get_object(wc + Vector2i(xx, yy)) == Defs.O_WEB:
								Game.world.set_object(wc + Vector2i(xx, yy), 0)
				for e in Skills.in_circle(at, r, team):
					if t.get("no_players", false) and e is Player:   # EMP: machines and creatures only
						continue
					var hd := dmg
					if t.get("holy", false):
						hd *= 4.0 if e is Enemy and e.def.get("undead", false) else 0.5
					e.take_damage(hd, self)
					if is_instance_valid(e) and not e.dead and t.has("stun"):   # EMP grenade
						e.add_status("stun", float(t.stun))
					elif is_instance_valid(e) and not e.dead and not t.get("holy", false):
						e.poison(dmg * 0.25, float(t.get("burn", t.get("poison", 4.0))))
						if t.has("poison"):
							e.add_status("slow", 2.0))
		inventory.take_from_slot(selected)
		if inventory.slots[selected] == null:
			selected = -1
		return true
	# movement gear
	if item_cd.get(id, 0.0) > 0.0:
		Game.message("%s: %ds" % [Items.name_of(id), ceili(item_cd[id])], Color(0.8, 0.8, 1))
		return true
	var reach_px := float(d.get("range", 200))
	var w := Game.world
	var land := Vector2.INF
	match String(d.gear):
		"glide", "climb":
			var dist := minf(reach_px, m.distance_to(global_position))
			land = global_position + dir * dist
			for k in range(1, 12):
				var gc := w.world_to_cell(global_position.lerp(land, k / 12.0))
				if Defs.ground(w.get_ground(gc)).get("high", false):
					Game.message("The dungeon walls are too high.", Color(1, 0.7, 0.5))
					return true
			var tries := 0
			while not w.is_walkable_static(w.world_to_cell(land)) and tries < 12:
				land -= dir * 12.0
				tries += 1
			if d.gear == "climb":
				var blocked := false
				for k in range(1, 9):
					var c := w.world_to_cell(global_position.lerp(land, k / 9.0))
					if not w.is_walkable_static(c):
						blocked = true
				if not blocked:
					Game.message("Nothing to climb there.", Color(1, 0.7, 0.5))
					return true
		"hook":
			var hit := Vector2.INF
			for k in range(1, int(reach_px / 8.0)):
				var p2 := global_position + dir * 8.0 * k
				if p2.distance_to(m) < 6.0 or p2.distance_to(global_position) > m.distance_to(global_position) + 16.0:
					break
				if not w.is_walkable_static(w.world_to_cell(p2)) and not Defs.ground(w.get_ground(w.world_to_cell(p2))).get("low", false):
					hit = p2
					break
			if hit == Vector2.INF:
				Game.message("The hook needs something to grab (tree, rock, wall).", Color(1, 0.7, 0.5))
				return true
			land = hit - dir * 20.0
			Effect.lane(global_position, dir, global_position.distance_to(hit), 3.0, Color(0.8, 0.7, 0.5))
	if land == Vector2.INF or not w.is_walkable_static(w.world_to_cell(land)) or land.distance_to(global_position) < 20.0:
		Game.message("Can't go there.", Color(1, 0.7, 0.5))
		return true
	var dur: float = {"glide": 0.6, "climb": 0.8, "hook": 0.3}[d.gear]
	collision_mask = 0
	_vault_t = dur
	_vault_len = dur
	force_move((land - global_position) / dur, dur)
	_last_cell = cell()
	item_cd[id] = float(d.cd)
	return true


func left_click(m: Vector2) -> void:
	if _net("left_click", [m]):
		return
	var w := Game.world
	var c := w.world_to_cell(m)
	if not selected_use_item().is_empty():
		use_at(m)
		return
	var build := selected_build_item()
	if not build.is_empty():
		if World.dist(cell(), c) > BUILD_RANGE:
			Game.message("Too far away.", Color(1, 0.7, 0.5))
		elif not w.can_place(c, build):
			Game.message("You can't build there.", Color(1, 0.7, 0.5))
		elif Game.match_mgr and not Game.match_mgr.can_build_at(self, c, build):
			msg(Game.match_mgr.build_block_reason(self, c, build), Color(1, 0.7, 0.5))
		else:
			w.place(c, build, team)
			if Defs.obj(w.get_object(c)).has("lure"):
				w.lures[c] = Defs.LURE_TIME
			var od_p := Defs.obj(w.get_object(c))
			if od_p.has("trap") and has_milestone("quick_setup") and randf() < 0.3:
				Game.float_text(global_position + Vector2(0, -40), "spare trap!", Orders.ORDERS.trickster.color)
			else:
				inventory.take_from_slot(selected)
		return
	if manning != NO_CELL:
		fire_machine(m)
		return
	inspect(m)


func fire_machine(m: Vector2) -> void:
	if DefenseManager.inst == null:
		return
	var left := DefenseManager.inst.fire_manned(manning, m)
	if left == 0.0:
		face_toward(m)
	elif left > 0.0 and _reload_msg_t <= 0.0:
		_reload_msg_t = 0.5
		msg("Reloading... %.1fs" % left, Color(0.85, 0.85, 0.9))


func leave_machine() -> void:
	if manning == NO_CELL:
		return
	manning = NO_CELL
	msg("You step off.", Color(0.85, 0.85, 0.9))


func inspect(m: Vector2) -> void:
	var w := Game.world
	var cr := w.creature_at_point(m)
	if cr != null:
		if cr == self:
			Game.message("You see yourself. %d / %d HP." % [ceili(hp), int(max_hp)])
		else:
			Game.message("You see a %s (level %d). %d / %d HP." % [cr.display_name, cr.level, ceili(cr.hp), int(cr.max_hp)])
		return
	var c := w.world_to_cell(m)
	for d in w.floor_items.get_children():
		if d is ItemDrop and d.position.distance_to(m) < 14.0:
			Game.message("You see %d %s." % [d.count, Items.name_of(d.item_id)])
			return
	var o := Defs.obj(w.get_object(c))
	if not o.is_empty():
		var hint := ""
		if o.get("nest", false):
			var tool: String = o.harvest.tool
			hint = "  A creature home. Right click to destroy it" + (" (needs a %s)." % tool if tool != "" else ".")
		elif o.has("harvest"):
			var tool: String = o.harvest.tool
			hint = "  Right click to gather" + (" (needs a %s)." % tool if tool != "" else ".")
		elif o.has("cave"):
			hint = "  Right click to go down." if o.cave == "enter" else "  Right click to climb up."
		elif o.get("dungeon", "") == "enter":
			var dg := w.layout.dungeon_for_entrance(c)
			if not dg.is_empty():
				Game.message("You see the entrance to %s: a %s dungeon, level %d. Right click to enter (needs level %d)." % [
					Dungeons.display_name(dg), dg.size, int(dg.level), Dungeons.MIN_LEVEL], Color(0.85, 0.75, 1))
				return
		elif o.get("dungeon", "") == "exit":
			hint = "  Right click to leave the dungeon."
		elif o.has("locked"):
			hint = "  Needs a Rusty Key."
		elif o.has("sealed"):
			hint = "  " + String(o.get("sealed_hint", "Opens when the base's core is taken: guaranteed gear inside."))
		elif o.has("pit"):
			hint = "  Right click to climb down." if o.get("roped", false) else "  Something glints far below. You'd need a Rope."
		elif o.has("rope_up"):
			hint = "  Right click to climb up."
		elif o.has("shrine"):
			hint = "  Right click to pray."
		elif o.has("coffin"):
			hint = "  Right click to open... if you dare."
		elif o.has("dtrap"):
			hint = "  It looks a little loose."
		elif o.has("ufo"):
			hint = "  Right click to wake it up... its crew will come out fighting."
		elif o.has("chest"):
			hint = "  Right click to open."
		elif o.has("use"):
			hint = "  Right click to open / close."
		elif o.has("station"):
			hint = "  Crafting station: stand near it (or carry it) and press B."
		Game.message("You see a %s.%s" % [o.name, hint])
	else:
		Game.message("You see %s." % String(Defs.ground(w.get_ground(c)).get("name", "nothing")).replace("_", " "))


func right_click(m: Vector2, shift: bool) -> void:
	if _net("right_click", [m, shift]):
		return
	if manning != NO_CELL:
		leave_machine()
	_amove_point = null
	_hold_move = false
	if kit != null and kit.try_blink(m):
		return
	var w := Game.world
	var cr := w.creature_at_point(m, 20.0 if remote else 6.0, self)   # never click yourself
	if cr != null and cr != self and cr.team != team:
		target = cr
		_action = {}
		_windup = -1.0
		Effect.click_marker(cr.global_position, true)
		return
	target = null
	struct_target = NO_CELL
	var c := w.world_to_cell(m)
	var o := Defs.obj(w.get_object(c))
	var rules = RaidMode.core_rules()
	if rules != null and rules.can_break_core(self, c):   # the raid core: hold still next to it to break it
		_start_action("break_core", c, MatchManager.CORE_BREAK_PHASE)
		return
	if w.can_damage_structure(c, team):
		struct_target = c
		_action = {}
		Effect.click_marker(w.cell_pos(c), true)
		return
	if shift and o.has("build"):
		if w.owner_of(c) != team:
			return
		if o.get("core", false) and Game.match_mgr and not Game.match_mgr.can_move_core():
			msg("The core can only be moved during prep.", Color(1, 0.7, 0.5))
			return
		_start_action("dismantle", c, 0.0)
	elif DefenseManager.mannable(o) and w.owner_of(c) == team:
		_start_action("man", c, 0.0)
	elif o.has("cave"):
		_start_action("cave", c, 0.0)
	elif o.has("dungeon") or o.has("locked") or o.has("pit") or o.has("rope_up") or o.has("shrine") or o.has("coffin"):
		_start_action("dungeon", c, 1.2 if o.has("coffin") else 0.0)
	elif o.has("sealed"):
		Game.message(String(o.get("sealed_msg", "Sealed tight. Take this base's core (hack its command console / kill the hive heart) and it opens.")), Color(1, 0.6, 0.45))
	elif o.has("chest"):
		_start_action("chest", c, 0.0)
	elif o.has("ufo"):
		_start_action("ufo", c, 0.0)
	elif o.has("use"):
		_start_action("use", c, 0.0)
	elif o.has("harvest"):
		var h: Dictionary = o.harvest
		var sp := tool_speed(h.tool)
		if sp <= 0.0:
			Game.message("You need a %s." % h.tool, Color(1, 0.7, 0.5))
			return
		_start_action("harvest", c, float(h.time) / sp)
	else:
		_action = {}
		Effect.click_marker(m, false)
		move_to(m)
		_hold_move = true
		_hold_t = 0.12


func _start_action(type: String, c: Vector2i, dur: float) -> void:
	target = null
	_action = {"type": type, "cell": c, "t": 0.0, "dur": dur}
	move_to(Game.world.cell_pos(c))


func action_progress() -> float:
	if _action.is_empty() or not _action.type in ["harvest", "break_core"] or _action.t <= 0.0:
		return -1.0
	return clampf(_action.t / maxf(0.01, _action.dur), 0.0, 1.0)


# ================================================================ health
# ---- who you're fighting: your summons only go after these (anything you hit, that hit you, or that hit them)
const FOE_MEMORY := 10.0
var _foes := {}   # Creature -> Game.time of the last blow either way


func mark_foe(e: Creature) -> void:
	if e == null or not is_instance_valid(e) or e == self:
		return
	if e is Ally and e._owner() == self:
		return
	_foes[e] = Game.time


func is_foe(e: Creature) -> bool:
	if not _foes.has(e):
		return false
	if not is_instance_valid(e) or e.dead or Game.time - float(_foes[e]) > FOE_MEMORY:
		_foes.erase(e)
		return false
	return true


func take_damage(amount: float, attacker: Creature = null, melee: bool = false) -> void:
	if attacker != null and is_instance_valid(attacker) and attacker != self and not dead:
		mark_foe(attacker)
		if attacker is Player:
			attacker.mark_foe(self)
	var hp0 := hp
	var was_dead := dead
	_take_damage(amount, attacker, melee)
	if CombatLog.active and not was_dead and hp < hp0:
		CombatLog.damage(self, attacker if is_instance_valid(attacker) else null, hp0 - maxf(hp, 0.0), _dot_src,
			_dot_by if is_instance_valid(_dot_by) else null)


func _melee_from(attacker: Creature, melee: bool) -> bool:
	## A melee hit (Parry, Brace, thorns, Shield Mastery react to these): a monster's swing or lunge,
	## or the other player's melee attack or melee skill (Skills.hit passes melee for those).
	if attacker == null or not is_instance_valid(attacker) or attacker.global_position.distance_to(global_position) >= 90.0:
		return false
	if attacker is Enemy:
		return attacker.state in ["windup", "lunging", "recover"]
	return attacker is Player and melee


func armor_reduce(amount: float, pvp: bool) -> float:
	## Monsters: armor takes a flat amount off every hit. The other player: armor takes a share
	## (fast weapons with small hits stay useful against heavy armor).
	if has_status("pierced"):
		return maxf(1.0, amount)
	var d := maxf(0.0, defense())
	if pvp:
		return maxf(1.0, amount * (1.0 - d / (d + PVP_ARMOR_K)))
	return maxf(1.0, amount - d)


func _take_damage(amount: float, attacker: Creature = null, melee: bool = false) -> void:
	if dead or _invuln_t > 0.0 or (Game.cheats.get("god", false) and not remote):
		return
	if kit != null and kit.frozen():
		return
	if attacker is Player and attacker != self and amount > 0.0:   # player vs player: fights last longer
		amount *= PVP_DAMAGE_MULT * float(PVP_CLASS_MULT.get(attacker.char_class, 1.0)) * float(PVP_WEAPON_MULT.get(attacker.weapon_class(), 1.0))
		amount *= pvp_taken_factor()
		_pvp_hit_frame = Engine.get_process_frames()
	elif attacker is Ally and amount > 0.0 and attacker._owner() != self and attacker.team != team:   # another player's summon
		amount *= PVP_SUMMON_MULT * pvp_taken_factor()
	if kit != null and amount > 0.0:
		amount = kit.filter_damage(amount, attacker, _melee_from(attacker, melee))
		if amount <= 0.0:
			return
	if attacker != null and amount > 0.0:
		var is_melee := _melee_from(attacker, melee)
		if stances.has("evasion"):
			Game.float_text(global_position + Vector2(0, -30), "dodge", Color(0.6, 1, 0.8))
			return
		if stances.has("brace") and ((attacker is Enemy and attacker.state == "lunging") or (attacker is Player and is_melee)):
			Skills.hit(self, attacker, float(Skills.ranked("brace", skill_rank("brace")).mult), {"stun": 2.0, "class": "spear"})
			Game.float_text(global_position + Vector2(0, -44), "Impaled!", Color(1, 0.8, 0.4))
			return
		if stances.has("parry") and is_melee:
			stances.erase("parry")
			attacker.add_status("stun", 1.5)
			Game.float_text(global_position + Vector2(0, -44), "Parry!", Color(0.9, 0.95, 1))
			gain_weapon_xp("sword", 15.0)
			if skills_owned.has("sword_riposte"):
				_riposte = true
				var pi := loadout.find("parry")
				if pi >= 0:
					cooldowns[pi] *= 0.25
			return
		var all_round := has_milestone("hold_the_line")   # Block / Shield Wall cover every direction (no standing still needed)
		if stances.has("shield_wall") and (all_round or _in_front(attacker, 70.0)):
			Game.float_text(global_position + Vector2(0, -30), "blocked", Color(0.6, 0.8, 1))
			gain_weapon_xp("shield", amount)
			_gain_resolve(amount)
			return
		var blocked := false
		if stances.has("block") and (all_round or _in_front(attacker, 80.0 if skills_owned.has("shield_quick") else 60.0)):
			var stop_k := minf(0.95, 0.7 + order_minor("block"))
			if has_milestone("shield_mastery") and is_melee:
				attacker.take_damage(amount * stop_k * 0.2, self)
			_gain_resolve(amount * stop_k)
			amount *= 1.0 - stop_k
			blocked = true
			gain_weapon_xp("shield", amount * 2.0)
			if has_milestone("retaliation"):
				_retaliation = true
		var dodge := dodge_chance()
		if _coat_slime > 0:
			_coat_slime -= 1
			if _coat_slime == 0:
				Game.message("Your slime coating wore off.", Color(0.6, 0.8, 0.6))
		if not blocked and randf() < dodge:
			Game.float_text(global_position + Vector2(0, -30), "dodge", Color(0.6, 1, 0.8))
			if kit != null:
				kit.on_dodge()
			return
		if stances.has("berserk"):
			amount *= 1.25
		if _fortress_t > 0.0:
			amount *= 0.2
		if _citadel_t > 0.0:
			attacker.take_damage(amount * 0.65, self)
			amount *= 0.3
		amount = armor_reduce(amount, attacker is Player and attacker != self)
		if not blocked:
			_gain_resolve(amount)
		if is_melee:
			var reflect := order_minor("thorns")
			if has_shield() and skills_owned.has("shield_spikes"):
				reflect += 0.3
			for g in _gear():
				reflect += float(g.get("thorns", 0.0))
			if reflect > 0.0:
				attacker.take_damage(amount * reflect, self)
		if weapon_class() == "axe" and skills_owned.has("axe_rage"):
			_rage = mini(_rage + 1, 5)
			_rage_t = 8.0
		_since_combat = 0.0
		# barrier soaks first
		if barrier > 0.0:
			var soak := minf(barrier, amount)
			barrier -= soak
			amount -= soak
			if amount <= 0.0:
				Game.float_text(global_position + Vector2(0, -30), "absorbed", Color(0.7, 0.8, 1))
				return
		var lethal := hp - roundf(amount) <= 0.0
		if has_milestone("unbreakable") and _unbreak_cd <= 0.0 and hp > max_hp * 0.5 and lethal:
			_unbreak_cd = 30.0
			amount = hp - 1.0
			Game.float_text(global_position + Vector2(0, -50), "Unbreakable!", Orders.ORDERS.bastion.color)
	# Crimson Frenzy / Crimson Avatar: can't die from anything (hits, poison, bleeding...)
	if amount > 0.0 and hp - roundf(amount) <= 0.0 and (_frenzy_t > 0.0 or _avatar_t > AVATAR_LEN - AVATAR_IMMORTAL):
		amount = maxf(0.0, hp - 1.0)
	if amount > 0.0 and hp - roundf(amount) <= 0.0 and kit != null and kit.prevent_death():
		amount = maxf(0.0, hp - 1.0)
	super.take_damage(amount, attacker, melee)
	if dead:
		return
	if kit != null:
		kit.after_damaged()
	if has_milestone("crimson_frenzy") and _frenzy_cd <= 0.0 and hp < max_hp * 0.2:
		_frenzy_cd = 90.0
		_frenzy_t = 4.0
		Game.float_text(global_position + Vector2(0, -50), "CRIMSON FRENZY!", Orders.ORDERS.blood.color)
	if has_milestone("living_fortress") and _fortress_cd <= 0.0 and hp < max_hp * 0.3:
		_fortress_cd = 90.0
		_fortress_t = 6.0
		stop()
		Game.float_text(global_position + Vector2(0, -50), "LIVING FORTRESS!", Orders.ORDERS.bastion.color)


func _gain_resolve(amount: float) -> void:
	if not has_milestone("resolve"):
		return
	var before := resolve
	var k := 2.0 if has_milestone("hold_the_line") and _still_t >= 0.5 else 1.0
	resolve = minf(100.0, resolve + amount * 0.8 * k)
	if has_milestone("rally") and before < 100.0 and resolve >= 100.0:
		heal(max_hp * 0.15)
		Game.float_text(global_position + Vector2(0, -50), "Rally!", Orders.ORDERS.bastion.color)


func die() -> void:
	super()
	visible = false
	collision_layer = 0
	target = null
	_action = {}
	stances.clear()
	_respawn_t = RESPAWN_TIME
	msg("You are dead.", Color(1, 0.3, 0.3))
	if Game.match_mgr and Game.match_mgr.phase in ["staging", "raid"]:
		Game.match_mgr.on_player_died(self)


func teleport(p: Vector2, keep_enemies: bool = false) -> void:
	stop()
	target = null
	_action = {}
	global_position = p
	_last_cell = cell()
	Game.world.stream_around(p, true)
	if not keep_enemies:
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
	var cam := get_viewport().get_camera_2d()
	if cam:
		cam.reset_smoothing()


func _respawn() -> void:
	dead = false
	hp = max_hp
	food = maxf(food, 120.0)
	visible = true
	collision_layer = 2
	teleport(respawn_point if respawn_point != Vector2.INF else Game.world.cell_pos(Game.world.spawn_cell), Game.in_match())


class ProgressBarDraw extends Node2D:
	var player: Player

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k := player.action_progress()
		if k >= 0.0:
			draw_rect(Rect2(-14, 0, 28, 5), Color(0, 0, 0, 0.85))
			draw_rect(Rect2(-13, 1, 26 * k, 3), Color(0.95, 0.85, 0.3))
		# stance auras
		for s in player.stances:
			var col: Color = Skills.CLASS_COLORS[Skills.DEFS[s].class]
			if s in ["block", "shield_wall", "reflect"]:
				var a := player.facing.angle()
				draw_arc(Vector2(0, 33), 18.0, a - 1.0, a + 1.0, 12, Color(col, 0.9), 3.0)
			else:
				draw_arc(Vector2(0, 33), 15.0, 0, TAU, 20, Color(col, 0.6), 2.0)


class OrderAura extends Node2D:
	## The order's visual signature around the knight; stronger every 25 points.
	var player: Player
	var _t := 0.0
	var _drops: Array = []

	func _process(delta: float) -> void:
		_t += delta
		if player.look_order == "blood":
			var rate := 1.5 + 6.0 * (1.0 - player.hp / player.max_hp) + player.look_tier() * 1.5
			if randf() < rate * delta:
				_drops.append([Vector2(randf_range(-10, 10), randf_range(-26, -6)), 0.0])
		for d in _drops:
			d[1] += delta
			d[0].y += 18.0 * delta
		_drops = _drops.filter(func(d): return d[1] < 0.9)
		queue_redraw()

	func _draw() -> void:
		if player.dead or player.look_order == "":
			return
		var tier := player.look_tier()
		var col: Color = Orders.ORDERS[player.look_order].color
		match player.look_order:
			"bastion":
				var k := 0.15 + 0.12 * tier + 0.4 * player.resolve / 100.0
				draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.5))
				draw_arc(Vector2.ZERO, 16.0 + tier * 2.0, 0, TAU, 32, Color(col, k), 2.0 + tier)
				draw_set_transform(Vector2.ZERO)
				if player.resolve >= 100.0:
					draw_arc(Vector2(0, -12), 20.0, 0, TAU, 32, Color(1, 0.95, 0.6, 0.5 + 0.3 * sin(_t * 6.0)), 2.0)
			"blood":
				for d in _drops:
					draw_circle(d[0], 1.6, Color(0.75, 0.05, 0.1, 1.0 - d[1] / 0.9))
				if tier > 0:
					draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.5))
					draw_arc(Vector2.ZERO, 15.0, 0, TAU, 28, Color(0.6, 0.05, 0.1, 0.25 + 0.1 * tier), 2.0 + tier)
					draw_set_transform(Vector2.ZERO)
			"constellation":
				var n := 2 + tier * 2
				for i in n:
					var a := _t * (0.8 + 0.1 * i) + i * TAU / n
					var p := Vector2(cos(a) * 18.0, sin(a) * 7.0 - 12.0)
					var tw := 0.5 + 0.5 * sin(_t * 5.0 + i * 1.7)
					draw_circle(p, 1.2 + tw, Color(0.85, 0.9, 1.0, 0.6 + 0.4 * tw))


func match_role() -> String:
	## "defender" / "attacker" in a 1v1 / 2v2 ("" outside a match). A remote player (driven by another
	## computer) has the role of that computer's player.
	if not Game.in_match():
		return ""
	if remote:
		if Game.net and Game.net.mode == "2v2":
			return Game.net.team_of(peer_id)
		return "attacker"
	return Game.match_mgr.role
