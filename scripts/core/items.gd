extends Node
## Item + recipe database (autoload "Items"). Loaded from data/*.json.
## Icons are looked up by convention at res://assets/items/<id>.png.

var defs: Dictionary = {}
var recipes: Array = []
var abilities: Dictionary = {}
var _icons: Dictionary = {}


func _ready() -> void:
	defs = _load_json("res://data/items.json")
	recipes = _load_json("res://data/recipes.json")
	abilities = _load_json("res://data/abilities.json")


func _load_json(path: String) -> Variant:
	var txt := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	if data == null:
		push_error("Failed to parse " + path)
	return data


func get_def(id: String) -> Dictionary:
	return defs.get(id, {})


func name_of(id: String) -> String:
	return get_def(id).get("name", id)


func max_stack(id: String) -> int:
	return int(get_def(id).get("stack", 999))


func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var p := "res://assets/items/%s.png" % id
		_icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]


func ability_icon(id: String) -> Texture2D:
	var key := "ab_" + id
	if not _icons.has(key):
		var p := "res://assets/abilities/%s.png" % abilities.get(id, {}).get("icon", "")
		_icons[key] = load(p) if ResourceLoader.exists(p) else null
	return _icons[key]


const RARITY := {"uncommon": Color(0.4, 0.95, 0.4), "rare": Color(0.4, 0.65, 1.0), "epic": Color(0.8, 0.45, 1.0), "legendary": Color(1.0, 0.6, 0.2)}


# basic gathering tools anyone can craft, whatever their class (archers and mages still need to chop wood)
const SHARED_TOOLS := ["copper_axe", "iron_axe"]


func class_owner(id: String) -> String:
	## Which character class an item is gear for: "knight" / "archer" / "mage", or "" for everyone.
	if id in SHARED_TOOLS:
		return ""
	var d := get_def(id)
	if d.has("shield"):
		var sc := String(d.get("class", ""))
		for ch in ["alien", "android", "human"]:
			if sc in Skills.classes_for(ch):
				return ch
		return "knight"
	if d.has("quiver") or d.get("ammo", false):
		return "archer"
	if d.has("tome"):
		return "mage"
	if d.get("weapon", false) and d.has("class"):
		var c := String(d["class"])
		for ch in ["knight", "archer", "mage", "alien", "android", "human"]:
			if c in Skills.classes_for(ch):
				return ch
	return ""


# Usable in every world even though they're gear / consumables (raid tools)
const SHARED_WORLD := ["siege_bomb", "spyglass", "copper_axe", "iron_axe"]


func world_of(id: String) -> String:
	## Which world an item belongs to: "medieval", "scifi", or "" (both: materials, building, defenses, tools, food).
	var d := get_def(id)
	if d.has("world"):
		return String(d.world)
	if id in SHARED_WORLD or d.has("tool") or d.has("place") or d.has("floor"):
		return ""
	for k in ["weapon", "armor", "boots", "ring", "amulet", "shield", "quiver", "tome", "ammo", "charm",
			"potion", "elixir", "heal", "throw", "merc", "buff", "coating", "use"]:
		if d.has(k):
			return "medieval"
	return ""


func in_world(id: String, world_kind: String) -> bool:
	var w := world_of(id)
	return w == "" or w == world_kind


func rarity_color(r: String) -> Color:
	return RARITY.get(r, Color(0.33, 0.38, 0.52))


func describe(id: String) -> String:
	var d := get_def(id)
	var lines: Array[String] = [name_of(id)]
	if d.has("rarity"):
		lines[0] += "   [%s%s]" % [String(d.rarity).capitalize(), " · dungeon only" if d.get("dungeon", false) else ""]
	if d.has("ring"):
		lines.append("Ring (right click to wear; you have two ring slots)")
	if d.has("amulet"):
		lines.append("Amulet (right click to wear)")
	for st in [["max_hp", "%+d max health", 1.0], ["dmg_pct", "%+d%% damage", 100.0], ["atk_speed", "%+d%% attack speed", 100.0],
			["lifesteal", "%d%% lifesteal", 100.0], ["cdr", "%d%% shorter cooldowns", 100.0],
			["thorns", "attackers take %d%% back", 100.0], ["crit", "%d%% critical hits", 100.0], ["poison_chance", "%d%% chance to poison", 100.0],
			["bleed_chance", "%d%% chance to bleed", 100.0], ["stun_chance", "%d%% chance to stun", 100.0], ["slow_chance", "%d%% chance to slow", 100.0], ["undead_bane", "%+d%% vs undead", 100.0],
			["execute", "%+d%% vs enemies under 30%% health", 100.0]]:
		if d.has(st[0]) and not d.has("desc"):
			lines.append(st[1] % int(round(float(d[st[0]]) * float(st[2]))))
	if d.get("trap_immune", false) and not d.has("desc"):
		lines.append("Light-footed: traps and webs can't catch you")
	if d.get("poison_immune", false) and not d.has("desc"):
		lines.append("Immune to poison")
	if d.has("boots"):
		lines.append("Boots: keep you out of bog muck and halve dungeon trap damage")
	if d.has("ammo"):
		lines.append("Right click to equip: every bow / crossbow shot uses one and gains its effect")
	if d.has("weapon"):
		lines.append("Weapon: %d damage, %.1fs per hit, reach %d" % [int(d.damage), float(d.attack_speed), int(d.get("reach", 26))])
		lines.append("Right click to equip")
	if d.has("armor"):
		lines.append("Armor: %d defense  (right click to equip)" % int(d.armor))
	if d.has("boots"):
		lines.append("Boots (right click to equip)")
	if d.has("dodge"):
		lines.append("%d%% dodge" % int(float(d.dodge) * 100))
	if d.has("speed"):
		lines.append("%+d%% move speed" % int(float(d.speed) * 100))
	if d.has("regen"):
		lines.append("Regenerates you slowly")
	if d.has("tool"):
		lines.append("%s, speed %.1f (works from your backpack)" % [String(d.tool).capitalize(), float(d.speed)])
	if d.has("food"):
		lines.append("Food: %d seconds  (right click / hotkey to eat)" % int(d.food))
	if d.has("heal"):
		lines.append("Heals %d HP  (right click / hotkey)" % int(d.heal))
	var lim_oid := Defs.object_id(String(d.get("place", "")))
	if MatchManager.BUILD_LIMITS.has(lim_oid):
		lines.append("1v1 limit: %d per player" % int(MatchManager.BUILD_LIMITS[lim_oid]))
	if d.has("place") or d.has("floor"):
		lines.append("Place it: right click it in your backpack, then left click the ground")
	if d.has("throw") or d.has("gear"):
		lines.append("Right click it in your backpack, then left click where to use it")
	if d.has("potion") or d.has("elixir"):
		lines.append("Right click to drink")
	if d.has("desc"):
		lines.append(String(d.desc))
	return "\n".join(lines)
