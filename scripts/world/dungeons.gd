class_name Dungeons
## Forest dungeons: themes, sizes and the room-and-corridor generator.
## Each dungeon's interior lives in its own sealed box in the strip right of the caves.
## You need level MIN_LEVEL to go in. 10 per map: 6 small, 3 medium, 1 large.
##
## A dungeon = rooms joined by corridors:
##   entrance   stairs back up
##   boss       the biggest room, farthest away: a mini-boss (small) or a boss with phases
##   treasure   dead-end rooms behind a GATE that needs something you made:
##                locked iron door  -> Rusty Key (found in a chest somewhere in the dungeon)
##                cracked wall      -> a pickaxe
##                rotten barricade  -> an axe
##                chasm             -> grappling hook or glider
##   vault      a sealed room with no door: tie a Rope to the deep pit to climb down
##   gauntlet   spike plates, arrow slits and gas vents (boots soften traps, light boots ignore them)
##   shrine     a one-time blessing
##   crypt / library / storage / nest / bog   themed rooms with monsters and loot
## Monsters are spawned room by room as you get close (DungeonManager).

const MIN_LEVEL := 15
const STRIDE := 170
const RESET_TIME := 600.0   # game seconds after clearing until it refills

const SIZES := {
	"small": {"box": 72, "rooms": 6, "levels": [15, 18], "corr": 2, "treasure": 1, "gauntlets": 1},
	"medium": {"box": 104, "rooms": 11, "levels": [18, 21], "corr": 3, "treasure": 2, "gauntlets": 1},
	"large": {"box": 150, "rooms": 19, "levels": [22, 25], "corr": 3, "treasure": 3, "gauntlets": 2},
}

const THEMES := {
	"kobold": {"names": {"small": "Kobold Den", "medium": "Kobold Warren"},
		"floor": Defs.G_CAVE_FLOOR, "wall": Defs.G_CAVE_WALL,
		"packs": [[["kobold", 2, 4], ["kobold_trapper", 0, 1]], [["giant_rat", 3, 5]], [["kobold", 1, 2], ["kobold_sapper", 1, 2]],
			[["kobold", 2, 3], ["cave_bat", 1, 2]], [["kobold_trapper", 1, 2], ["kobold_sapper", 1, 1]]],
		"rooms": ["storage", "storage", "bog", "nest"], "mini": "kobold_chieftain", "boss": "ogre_warlord", "statues": false},
	"crypt": {"names": {"small": "Forgotten Tomb", "medium": "Forgotten Crypt"},
		"floor": Defs.G_DUNGEON_FLOOR, "wall": Defs.G_DUNGEON_WALL,
		"packs": [[["skeleton_warrior", 2, 3]], [["ghoul", 2, 3]], [["cultist", 1, 1], ["skeleton_warrior", 1, 2]],
			[["wisp", 2, 3]], [["skeleton_warrior", 1, 1], ["skeleton_archer", 1, 2]], [["cave_bat", 3, 4]]],
		"rooms": ["crypt", "crypt", "library", "storage"], "mini": "grave_warden", "boss": "bone_lord", "statues": true},
	"fungal": {"names": {"small": "Mushroom Grotto", "medium": "Fungal Hollow"},
		"floor": Defs.G_MOSS_FLOOR, "wall": Defs.G_DUNGEON_WALL,
		"packs": [[["myconid", 2, 3]], [["giant_spider", 1, 1], ["spiderling", 3, 4]], [["gel_cube", 1, 1], ["giant_rat", 1, 2]],
			[["giant_rat", 3, 4]], [["cave_bat", 2, 3], ["myconid", 1, 1]]],
		"rooms": ["bog", "bog", "nest", "storage"], "mini": "myconid_elder", "boss": "broodmother", "statues": false},
	"keep": {"names": {"large": "The Sunken Keep"},
		"floor": Defs.G_DUNGEON_FLOOR, "wall": Defs.G_DUNGEON_WALL,
		"packs": [[["animated_armor", 1, 2]], [["skeleton_warrior", 2, 3]], [["cultist", 1, 2], ["wisp", 1, 1]], [["ghoul", 2, 3]],
			[["kobold", 2, 3], ["kobold_sapper", 1, 1]], [["myconid", 1, 2], ["gel_cube", 1, 1]], [["giant_spider", 1, 1], ["spiderling", 2, 3]],
			[["gargoyle", 1, 2]]],
		"rooms": ["crypt", "library", "storage", "bog", "nest"], "minis": ["kobold_chieftain", "grave_warden", "myconid_elder"],
		"boss": "hollow_king", "statues": true},
}

# ---------------------------------------------------------------- loot
# [item, min, max, weight]
const LOOT_COMMON := [["coins", 10, 35, 10.0], ["lesser_heal_potion", 1, 3, 8.0], ["iron_ore", 2, 6, 6.0], ["torch", 2, 5, 5.0],
	["rope", 1, 2, 5.0], ["greater_heal_potion", 1, 1, 4.0], ["gem", 1, 1, 3.0], ["bone", 2, 5, 3.0], ["fire_bomb", 1, 2, 3.0],
	["holy_water", 1, 2, 2.0], ["escape_scroll", 1, 1, 2.0], ["old_page", 1, 3, 3.0], ["dungeon_key", 1, 1, 1.0]]
# uncommon: mostly weapons (every class has dungeon-only ones), some armor; no rings here any more
const LOOT_UNCOMMON := [["knights_longsword", 1, 1, 3.0], ["kobold_pike", 1, 1, 3.0], ["war_hammer", 1, 1, 3.0], ["bearded_axe", 1, 1, 3.0],
	["rat_shiv", 1, 1, 3.0], ["barrow_sabre", 1, 1, 3.0], ["kobold_cleaver", 1, 1, 3.0], ["grave_stiletto", 1, 1, 3.0],
	["bone_flail", 1, 1, 3.0], ["crypt_glaive", 1, 1, 3.0],
	["batwing_bow", 1, 1, 3.0], ["barrow_longbow", 1, 1, 3.0], ["kobold_arbalest", 1, 1, 3.0], ["gargoyle_sling", 1, 1, 3.0],
	["rat_skinner", 1, 1, 3.0],
	["spore_wand", 1, 1, 3.0], ["gravewood_staff", 1, 1, 3.0], ["warden_scepter", 1, 1, 3.0], ["cultist_ritual_dagger", 1, 1, 3.0],
	["crypt_runes", 1, 1, 3.0], ["cultist_grimoire", 1, 1, 3.0],
	["chainmail", 1, 1, 3.0], ["ratskin_boots", 1, 1, 3.0], ["kobold_scale_armor", 1, 1, 2.0], ["greater_heal_potion", 2, 3, 3.0]]
# rare weapons / armor: forest dungeons are for uncommon gear; these are a lucky find
const LOOT_RARE_GEAR := [["shadow_fang", 1, 1, 2.0], ["executioners_axe", 1, 1, 2.0], ["crypt_blade", 1, 1, 2.0], ["tower_shield", 1, 1, 2.0],
	["gargoyle_aegis", 1, 1, 2.0], ["cultist_robes", 1, 1, 2.0], ["bone_plate", 1, 1, 1.5], ["ironshod_boots", 1, 1, 2.0],
	["shadowstep_boots", 1, 1, 2.0], ["elven_longbow", 1, 1, 2.0], ["hunters_quiver", 1, 1, 2.0],
	["soul_reaper", 1, 1, 2.0], ["nightwhisper_bow", 1, 1, 2.0], ["lich_wand", 1, 1, 2.0], ["abyssal_kris", 1, 1, 2.0], ["gargoyle_maul", 1, 1, 2.0]]
# accessories (rings, amulets): a less common extra roll
const LOOT_ACCESSORY := [["ring_vigor", 1, 1, 2.0], ["ring_might", 1, 1, 2.0], ["ring_warding", 1, 1, 2.0], ["ring_swiftness", 1, 1, 2.0],
	["ring_endurance", 1, 1, 2.0], ["ring_haste", 1, 1, 1.5], ["ring_leech", 1, 1, 1.5], ["ring_focus", 1, 1, 1.5], ["ring_thorns", 1, 1, 1.5],
	["wisp_lantern", 1, 1, 1.5], ["bone_charm", 1, 1, 1.5]]
const LOOT_RARE := LOOT_RARE_GEAR + LOOT_ACCESSORY
# chest kind -> [common rolls, chance of an uncommon, chance of an accessory, extra uncommons, chance of a RARE weapon/armor]
const CHESTS := {
	"normal": [2, 0.35, 0.04, 0, 0.002],
	"rich": [3, 1.0, 0.15, 0, 0.01],
	"boss": [4, 1.0, 0.35, 1, 0.03],
}


static func theme_def(dg: Dictionary) -> Dictionary:
	return THEMES[dg.theme]


static func display_name(dg: Dictionary) -> String:
	return String(theme_def(dg).names.get(dg.size, "Dungeon"))


static func boss_kind(dg: Dictionary) -> String:
	var th := theme_def(dg)
	return String(th.mini) if dg.size == "small" else String(th.boss)


static func _pick(table: Array, rng: RandomNumberGenerator = null) -> Array:
	var total := 0.0
	for e in table:
		total += float(e[3])
	var r := (rng.randf() if rng else randf()) * total
	for e in table:
		r -= float(e[3])
		if r <= 0.0:
			return e
	return table.back()


static func roll_chest(kind: String) -> Array:
	var spec: Array = CHESTS.get(kind, CHESTS.normal)
	var got := []
	for i in int(spec[0]):
		var e := _pick(LOOT_COMMON)
		got.append([e[0], randi_range(int(e[1]), int(e[2]))])
	if randf() < float(spec[1]):
		got.append([_pick(LOOT_UNCOMMON)[0], 1])
	for i in int(spec[3]):
		got.append([_pick(LOOT_UNCOMMON)[0], 1])
	if randf() < float(spec[2]):
		got.append([_pick(LOOT_ACCESSORY)[0], 1])
	if randf() < float(spec[4]):
		got.append([_pick(LOOT_RARE_GEAR)[0], 1])
	return got


static func uncommon_gear() -> String:
	## A random uncommon weapon / armor piece (bosses always drop one).
	var gear := LOOT_UNCOMMON.filter(func(e): return Items.get_def(e[0]).get("weapon", false) or Items.get_def(e[0]).has("armor") or Items.get_def(e[0]).has("boots"))
	return String(_pick(gear)[0])


# ================================================================ generator
static func build(L: WorldLayout, dg: Dictionary) -> Dictionary:
	if dg.has("grid"):
		return dg.grid
	var rng := RandomNumberGenerator.new()
	rng.seed = L.seed * 57 + int(dg.id) * 1301 + 7
	var sz: Dictionary = SIZES[dg.size]
	var th := theme_def(dg)
	var S: int = sz.box
	var org: Vector2i = dg.origin
	var g := PackedByteArray()
	g.resize(S * S)
	g.fill(int(th.wall))
	var o := PackedByteArray()
	o.resize(S * S)
	var cw: int = sz.corr

	# ---- rooms: boss far up, entrance at the bottom, the rest anywhere
	var rooms: Array = []
	var bsz := Vector2i(20, 16) if dg.size == "large" else (Vector2i(16, 13) if dg.size == "medium" else Vector2i(13, 11))
	rooms.append({"rect": Rect2i(rng.randi_range(3, S - bsz.x - 3), rng.randi_range(3, maxi(4, S / 5)), bsz.x, bsz.y), "type": "boss"})
	var ex := Vector2i(9, 8)
	rooms.append({"rect": Rect2i(rng.randi_range(3, S - ex.x - 3), S - ex.y - rng.randi_range(3, 8), ex.x, ex.y), "type": "entrance"})
	var tries := 0
	while rooms.size() < int(sz.rooms) and tries < 4000:
		tries += 1
		var w := rng.randi_range(7, 13)
		var h := rng.randi_range(6, 10)
		var r := Rect2i(rng.randi_range(3, S - w - 3), rng.randi_range(3, S - h - 3), w, h)
		if _fits(rooms, r, 3):
			rooms.append({"rect": r, "type": "normal"})
	for rm in rooms:
		_fill(g, S, rm.rect, int(th.floor))

	# ---- corridors: spanning tree + a few loops
	var n := rooms.size()
	var in_tree := [0]
	var edges: Array = []   # [a, b, points]
	while in_tree.size() < n:
		var best := [-1, -1, 1e9]
		for a in in_tree:
			for b in n:
				if b in in_tree:
					continue
				var d := _center(rooms[a]).distance_to(_center(rooms[b]))
				if d < best[2]:
					best = [a, b, d]
		in_tree.append(best[1])
		edges.append([best[0], best[1]])
	if dg.size != "small":
		for a in n:
			if rng.randf() < 0.2:
				var bb := -1
				var bd := 1e9
				for b in n:
					if b == a or _has_edge(edges, a, b):
						continue
					var d := _center(rooms[a]).distance_to(_center(rooms[b]))
					if d < bd:
						bd = d
						bb = b
				if bb >= 0 and bd < S * 0.35:
					edges.append([a, bb])
	for e in edges:
		e.append(_carve_corridor(g, S, _center(rooms[e[0]]), _center(rooms[e[1]]), cw, int(th.floor), rng))

	# the vault goes in after the corridors, only where it's solid rock all around
	var vault := {}
	if dg.size != "small" or rng.randf() < 0.5:
		for t in 3000:
			var r := Rect2i(rng.randi_range(3, S - 10), rng.randi_range(3, S - 9), 7, 6)
			if not _fits(rooms, r, 4):
				continue
			var solid := true
			for y in range(r.position.y - 2, r.end.y + 2):
				for x in range(r.position.x - 2, r.end.x + 2):
					if Defs.ground(g[y * S + x]).walk:
						solid = false
			if solid:
				vault = {"rect": r, "type": "vault"}
				_fill(g, S, r, int(th.floor))
				break

	var deg := []
	deg.resize(n)
	deg.fill(0)
	for e in edges:
		deg[e[0]] += 1
		deg[e[1]] += 1

	# ---- gated treasure rooms (dead ends only, never the main path)
	var gate_types := ["locked", "cracked", "barricade"]
	if cw >= 3:
		gate_types.append("chasm")
	var leafs := []
	for i in range(2, n):
		if deg[i] == 1:
			leafs.append(i)
	_shuffle(leafs, rng)
	var locked := 0
	var made := 0
	for li in leafs:
		if made >= int(sz.treasure):
			break
		var gt: String = gate_types[rng.randi() % gate_types.size()]
		if _make_gate(g, o, S, rooms, edges, li, gt, th, rng):
			rooms[li].type = "treasure"
			rooms[li]["gate"] = gt
			made += 1
			if gt == "locked":
				locked += 1

	# ---- what every room is
	var gauntlets := 0
	var shrine_done := false
	var themed: Array = th.rooms
	for i in n:
		var rm: Dictionary = rooms[i]
		if rm.type != "normal":
			continue
		var r: Rect2i = rm.rect
		var roll := rng.randf()
		if gauntlets < int(sz.gauntlets) and r.size.x >= 9 and r.size.y >= 7 and roll < 0.3:
			rm.type = "gauntlet"
			gauntlets += 1
		elif not shrine_done and roll < 0.42 and dg.size != "small" or (not shrine_done and dg.size == "small" and roll < 0.12):
			rm.type = "shrine"
			shrine_done = true
		elif roll < 0.8:
			rm.type = themed[rng.randi() % themed.size()]
		else:
			rm.type = "monsters"

	# ---- decorate + populate
	var spawns_lvl: int = int(dg.level)
	var arrow_traps := []
	var vents := []
	var chests := []      # [global cell, kind]
	var key_chests := []
	var monster_rooms := []
	var pit := Vector2i(-1, -1)
	for i in n:
		var rm: Dictionary = rooms[i]
		var r: Rect2i = rm.rect
		rm["spawns"] = []
		rm["center"] = org + r.get_center()
		match rm.type:
			"entrance":
				_obj(o, S, r.get_center(), Defs.O_DUNGEON_EXIT)
				_obj(o, S, r.position + Vector2i(1, 1), Defs.O_BRAZIER)
				_obj(o, S, r.position + Vector2i(r.size.x - 2, 1), Defs.O_BRAZIER)
			"boss":
				for px in range(r.position.x + 3, r.end.x - 2, 5):
					for py in [r.position.y + 3, r.end.y - 4]:
						_obj(o, S, Vector2i(px, py), Defs.O_PILLAR)
				for c in [r.position + Vector2i(1, 1), Vector2i(r.end.x - 2, r.position.y + 1), Vector2i(r.position.x + 1, r.end.y - 2), r.end - Vector2i(2, 2)]:
					_obj(o, S, c, Defs.O_BRAZIER)
				_scatter(o, g, S, r, Defs.O_SKULL_PILE, 4, rng, int(th.floor))
				var top := Vector2i(r.get_center().x, r.position.y + 4)
				if dg.theme == "keep":
					rm.spawns.append({"kind": th.boss, "cell": org + top, "level": spawns_lvl + 2, "boss": true})
				else:
					rm.spawns.append({"kind": boss_kind(dg), "cell": org + top, "level": spawns_lvl + (1 if dg.size == "small" else 2), "boss": true})
				var esc: Array = th.packs[rng.randi() % th.packs.size()]
				for k in mini(2, esc.size() + 1):
					var kd: String = esc[mini(k, esc.size() - 1)][0]
					rm.spawns.append({"kind": kd, "cell": org + r.get_center() + Vector2i(rng.randi_range(-4, 4), 2), "level": spawns_lvl})
			"treasure":
				_obj(o, S, r.get_center(), Defs.O_DCHEST_RICH)
				chests.append([org + r.get_center(), "rich"])
				for k in rng.randi_range(1, 2):
					var c := _free_cell(o, g, S, r, rng, int(th.floor))
					if c.x >= 0:
						_obj(o, S, c, Defs.O_DCHEST)
						chests.append([org + c, "normal"])
				_scatter(o, g, S, r, Defs.O_URN, rng.randi_range(2, 4), rng, int(th.floor), true)
				_obj(o, S, r.position + Vector2i(1, 1), Defs.O_BRAZIER)
				if rng.randf() < 0.5:   # someone guards the gold
					_add_pack(rm, th, org, spawns_lvl, rng, g, o, S, 1)
			"gauntlet":
				for y in range(r.position.y, r.end.y):
					for x in range(r.position.x, r.end.x):
						if (x + y) % 3 == 0 and rng.randf() < 0.7 and o[y * S + x] == 0:
							o[y * S + x] = Defs.O_SPIKE_PLATE
				for y in range(r.position.y + 1, r.end.y - 1, 2):
					var cl := Vector2i(r.position.x, y)
					o[y * S + cl.x] = Defs.O_ARROW_TRAP
					arrow_traps.append([org + cl, Vector2i(1, 0)])
				for k in rng.randi_range(1, 3):
					var c := _free_cell(o, g, S, r.grow(-1), rng, int(th.floor))
					if c.x >= 0:
						o[c.y * S + c.x] = Defs.O_VENT
						vents.append(org + c)
				if rng.randf() < 0.5:
					var c := _free_cell(o, g, S, r.grow(-1), rng, int(th.floor))
					if c.x >= 0:
						_obj(o, S, c, Defs.O_DCHEST)
						chests.append([org + c, "normal"])
			"shrine":
				_obj(o, S, r.get_center(), Defs.O_SHRINE)
				_obj(o, S, r.position + Vector2i(1, 1), Defs.O_BRAZIER)
				_obj(o, S, r.end - Vector2i(2, 2), Defs.O_BRAZIER)
			_:
				# monster rooms with a theme
				monster_rooms.append(i)
				match rm.type:
					"crypt":
						for k in rng.randi_range(2, 4):
							var c := _wall_cell(o, g, S, r, rng, int(th.floor))
							if c.x >= 0:
								o[c.y * S + c.x] = Defs.O_COFFIN
						_scatter(o, g, S, r, Defs.O_BONES, 3, rng, int(th.floor))
					"library":
						for x in range(r.position.x + 1, r.end.x - 1):
							if rng.randf() < 0.65 and o[r.position.y * S + x] == 0:
								o[r.position.y * S + x] = Defs.O_BOOKSHELF
					"storage":
						_scatter(o, g, S, r, Defs.O_BARREL, rng.randi_range(1, 3), rng, int(th.floor), true)
						_scatter(o, g, S, r, Defs.O_CRATE, rng.randi_range(1, 3), rng, int(th.floor), true)
						_scatter(o, g, S, r, Defs.O_URN, rng.randi_range(1, 3), rng, int(th.floor), true)
					"nest":
						_scatter(o, g, S, r, Defs.O_WEB, rng.randi_range(4, 8), rng, int(th.floor))
						_scatter(o, g, S, r, Defs.O_BONES, 2, rng, int(th.floor))
					"bog":
						for y in range(r.position.y, r.end.y):
							for x in range(r.position.x, r.end.x):
								if L.n_detail.get_noise_2d(org.x + x, org.y + y) > -0.05:
									g[y * S + x] = Defs.G_BOG
						_scatter(o, g, S, r, Defs.O_MUSHROOM, 3, rng, Defs.G_BOG)
						var c := _free_cell(o, g, S, r.grow(-1), rng, -1)
						if c.x >= 0:
							o[c.y * S + c.x] = Defs.O_VENT
							vents.append(org + c)
				if r.size.x >= 11 and r.size.y >= 9:
					for c in [r.position + Vector2i(3, 2), Vector2i(r.end.x - 4, r.position.y + 2), Vector2i(r.position.x + 3, r.end.y - 3), Vector2i(r.end.x - 4, r.end.y - 3)]:
						if o[c.y * S + c.x] == 0:
							o[c.y * S + c.x] = Defs.O_PILLAR
				if rng.randf() < 0.5:
					var c := _wall_cell(o, g, S, r, rng, -1)
					if c.x >= 0:
						o[c.y * S + c.x] = Defs.O_BRAZIER
				_scatter(o, g, S, r, Defs.O_SKULL_PILE if dg.theme != "fungal" else Defs.O_MUSHROOM, rng.randi_range(0, 2), rng, -1)
				_add_pack(rm, th, org, spawns_lvl, rng, g, o, S, 1 if r.get_area() < 70 else 2)
				if rng.randf() < 0.35:
					var c := _wall_cell(o, g, S, r, rng, -1)
					if c.x >= 0:
						o[c.y * S + c.x] = Defs.O_DCHEST
						chests.append([org + c, "normal"])
				if th.statues and rng.randf() < 0.3:
					var c := _wall_cell(o, g, S, r, rng, -1)
					if c.x >= 0:
						rm.spawns.append({"kind": "gargoyle", "cell": org + c, "level": spawns_lvl})
	# mini-bosses in the big keep guard the deepest normal rooms
	if dg.theme == "keep":
		var cands := monster_rooms.duplicate()
		cands.sort_custom(func(a, b): return _center(rooms[a]).y < _center(rooms[b]).y)
		var minis: Array = th.minis.duplicate()
		_shuffle(minis, rng)
		for k in mini(2, cands.size()):
			var rm: Dictionary = rooms[cands[k]]
			rm.spawns.append({"kind": minis[k], "cell": rm.center, "level": spawns_lvl, "boss": true, "mini_in_keep": true})
	# a mimic hides among the chests
	if dg.size == "large" or (dg.size == "medium" and rng.randf() < 0.5) or rng.randf() < 0.2:
		if not monster_rooms.is_empty():
			var rm: Dictionary = rooms[monster_rooms[rng.randi() % monster_rooms.size()]]
			var c := _wall_cell(o, g, S, rm.rect, rng, -1)
			if c.x >= 0:
				rm.spawns.append({"kind": "mimic", "cell": org + c, "level": spawns_lvl})
	# keys: every locked door has a key in a chest somewhere you can reach
	for k in locked:
		var normal_chests := chests.filter(func(ch): return ch[1] == "normal" and not ch[0] in key_chests and _room_of(rooms, ch[0] - org) >= 0 and rooms[_room_of(rooms, ch[0] - org)].type != "treasure")
		if normal_chests.is_empty() and not monster_rooms.is_empty():
			var rm: Dictionary = rooms[monster_rooms[rng.randi() % monster_rooms.size()]]
			var c := _wall_cell(o, g, S, rm.rect, rng, -1)
			if c.x < 0:
				c = _free_cell(o, g, S, rm.rect, rng, -1)
			if c.x >= 0:
				o[c.y * S + c.x] = Defs.O_DCHEST
				chests.append([org + c, "normal"])
				key_chests.append(org + c)
		elif not normal_chests.is_empty():
			key_chests.append(normal_chests[rng.randi() % normal_chests.size()][0])
	# the vault under the pit
	if not vault.is_empty():
		var host := monster_rooms.duplicate()
		if host.is_empty():
			host = [1]
		var rm: Dictionary = rooms[host[rng.randi() % host.size()]]
		pit = _free_cell(o, g, S, rm.rect.grow(-1), rng, -1)
		if pit.x >= 0:
			o[pit.y * S + pit.x] = Defs.O_PIT
			var vr: Rect2i = vault.rect
			_obj(o, S, vr.get_center() + Vector2i(0, 1), Defs.O_ROPE_UP)
			_obj(o, S, vr.position + Vector2i(1, 1), Defs.O_DCHEST_RICH)
			chests.append([org + vr.position + Vector2i(1, 1), "rich"])
			_obj(o, S, Vector2i(vr.end.x - 2, vr.position.y + 1), Defs.O_DCHEST_RICH)
			chests.append([org + Vector2i(vr.end.x - 2, vr.position.y + 1), "rich"])
			_scatter(o, g, S, vr, Defs.O_SKULL_PILE, 2, rng, -1)
			vault["pit"] = org + pit
			vault["rope"] = org + vr.get_center() + Vector2i(0, 1)
		else:
			vault = {}
	# traps along long corridors
	for e in edges:
		var pts: Array = e[2]
		if pts.size() >= 14 and rng.randf() < 0.4:
			for k in range(4, pts.size() - 4, rng.randi_range(3, 5)):
				var c: Vector2i = pts[k]
				if _room_of(rooms, c) < 0 and g[c.y * S + c.x] != Defs.G_CHASM and o[c.y * S + c.x] == 0:
					o[c.y * S + c.x] = Defs.O_SPIKE_PLATE

	dg["rooms"] = rooms
	dg["boss_room"] = 0
	dg["exit"] = org + rooms[1].rect.get_center()
	dg["arrow_traps"] = arrow_traps
	dg["vents"] = vents
	dg["chests"] = chests
	dg["key_chests"] = key_chests
	dg["vault"] = vault
	dg["grid"] = {"S": S, "g": g, "o": o}
	return dg.grid


# ---------------------------------------------------------------- helpers
static func _fits(rooms: Array, r: Rect2i, gap: int) -> bool:
	for rm in rooms:
		if rm.rect.grow(gap).intersects(r):
			return false
	return true


static func _center(rm: Dictionary) -> Vector2i:
	return rm.rect.get_center()


static func _has_edge(edges: Array, a: int, b: int) -> bool:
	for e in edges:
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return true
	return false


static func _fill(g: PackedByteArray, S: int, r: Rect2i, v: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			g[y * S + x] = v


static func _obj(o: PackedByteArray, S: int, c: Vector2i, id: int) -> void:
	o[c.y * S + c.x] = id


static func _carve_corridor(g: PackedByteArray, S: int, a: Vector2i, b: Vector2i, w: int, floor_id: int, rng: RandomNumberGenerator) -> Array:
	var pts: Array = []
	var p := a
	var horiz_first := rng.randf() < 0.5
	var legs := [Vector2i(b.x, a.y), b] if horiz_first else [Vector2i(a.x, b.y), b]
	pts.append(p)
	for goal in legs:
		while p != goal:
			p += Vector2i(signi(goal.x - p.x), signi(goal.y - p.y))
			pts.append(p)
	var lo := -(w / 2)
	for c in pts:
		for dy in range(lo, lo + w):
			for dx in range(lo, lo + w):
				var q: Vector2i = c + Vector2i(dx, dy)
				if q.x > 1 and q.y > 1 and q.x < S - 2 and q.y < S - 2 and (g[q.y * S + q.x] == Defs.G_DUNGEON_WALL or g[q.y * S + q.x] == Defs.G_CAVE_WALL):
					g[q.y * S + q.x] = floor_id
	return pts


static func _room_of(rooms: Array, c: Vector2i) -> int:
	for i in rooms.size():
		if rooms[i].rect.has_point(c):
			return i
	return -1


static func _flood(g: PackedByteArray, o: PackedByteArray, S: int, start: Vector2i) -> PackedByteArray:
	## Reachable cells walking (gates, pits and chasms block).
	var seen := PackedByteArray()
	seen.resize(S * S)
	var stack: Array[Vector2i] = [start]
	seen[start.y * S + start.x] = 1
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= S or q.y >= S:
				continue
			var i := q.y * S + q.x
			if seen[i] == 1 or not Defs.ground(g[i]).walk:
				continue
			var od := Defs.obj(o[i])
			if od.has("locked") or od.has("flood") or od.has("pit"):
				continue
			seen[i] = 1
			stack.append(q)
	return seen


static func _make_gate(g: PackedByteArray, o: PackedByteArray, S: int, rooms: Array, edges: Array, leaf: int, kind: String,
		th: Dictionary, rng: RandomNumberGenerator) -> bool:
	var edge: Array = []
	for e in edges:
		if e[0] == leaf or e[1] == leaf:
			edge = e
	if edge.is_empty():
		return false
	var pts: Array = edge[2].duplicate()
	if edge[0] == leaf:
		pts.reverse()
	var lr: Rect2i = rooms[leaf].rect
	var k := -1
	for i in pts.size():
		if lr.has_point(pts[i]):
			k = i
			break
	if k < 4:
		return false
	var g0 := g.duplicate()
	var o0 := o.duplicate()
	var w := 3 if kind == "chasm" else 1
	for back in range(1, 6):
		g.clear(); g.append_array(g0)
		o.clear(); o.append_array(o0)
		var at: int = k - back
		if at - w < 1:
			break
		var dir: Vector2i = pts[at + 1] - pts[at]
		var perp := Vector2i(dir.y, dir.x)
		for step in w:
			var c: Vector2i = pts[at - step]
			for t in range(-2, 3):
				var q: Vector2i = c + perp * t
				var i := q.y * S + q.x
				if not Defs.ground(g[i]).walk:
					continue
				match kind:
					"locked": o[i] = Defs.O_LOCKED_DOOR
					"cracked": o[i] = Defs.O_CRACKED_WALL
					"barricade": o[i] = Defs.O_ROTTEN_BARRICADE
					"chasm":
						g[i] = Defs.G_CHASM
						o[i] = 0
		if kind == "chasm":
			var post: Vector2i = pts[at + 1]
			o[post.y * S + post.x] = Defs.O_PILLAR   # something for a grappling hook to bite into
		# check: the treasure room is cut off, everything else still connects
		var seen := _flood(g, o, S, rooms[1].rect.get_center())
		var ok := seen[lr.get_center().y * S + lr.get_center().x] == 0
		for i in rooms.size():
			if i != leaf and seen[rooms[i].rect.get_center().y * S + rooms[i].rect.get_center().x] == 0:
				var cc: Vector2i = rooms[i].rect.get_center()
				if Defs.ground(g[cc.y * S + cc.x]).walk and not Defs.obj(o[cc.y * S + cc.x]).get("block", false):
					ok = false
		if ok:
			return true
	g.clear(); g.append_array(g0)
	o.clear(); o.append_array(o0)
	return false


static func _free_cell(o: PackedByteArray, g: PackedByteArray, S: int, r: Rect2i, rng: RandomNumberGenerator, ground_req: int) -> Vector2i:
	for t in 40:
		var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
		var i := c.y * S + c.x
		if o[i] == 0 and Defs.ground(g[i]).walk and (ground_req < 0 or g[i] == ground_req):
			return c
	return Vector2i(-1, -1)


static func _wall_cell(o: PackedByteArray, g: PackedByteArray, S: int, r: Rect2i, rng: RandomNumberGenerator, _gr: int) -> Vector2i:
	## A free cell along the room's top or side walls (keeps doorways clear).
	for t in 40:
		var c: Vector2i
		match rng.randi() % 3:
			0: c = Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), r.position.y)
			1: c = Vector2i(r.position.x, rng.randi_range(r.position.y + 1, r.end.y - 2))
			_: c = Vector2i(r.end.x - 1, rng.randi_range(r.position.y + 1, r.end.y - 2))
		var i := c.y * S + c.x
		if o[i] != 0 or not Defs.ground(g[i]).walk:
			continue
		# don't block a corridor mouth: the cell outside must be wall
		var out := c + (Vector2i(0, -1) if c.y == r.position.y else (Vector2i(-1, 0) if c.x == r.position.x else Vector2i(1, 0)))
		if Defs.ground(g[out.y * S + out.x]).walk:
			continue
		return c
	return Vector2i(-1, -1)


static func _scatter(o: PackedByteArray, g: PackedByteArray, S: int, r: Rect2i, id: int, n: int, rng: RandomNumberGenerator, ground_req: int, by_wall: bool = false) -> void:
	for k in n:
		var c := _wall_cell(o, g, S, r, rng, ground_req) if by_wall else _free_cell(o, g, S, r.grow(-1), rng, ground_req)
		if c.x >= 0:
			o[c.y * S + c.x] = id


static func _add_pack(rm: Dictionary, th: Dictionary, org: Vector2i, lvl: int, rng: RandomNumberGenerator,
		g: PackedByteArray, o: PackedByteArray, S: int, packs: int) -> void:
	for p in packs:
		var pack: Array = th.packs[rng.randi() % th.packs.size()]
		for entry in pack:
			for k in rng.randi_range(int(entry[1]), int(entry[2])):
				var c := _free_cell(o, g, S, rm.rect.grow(-1), rng, -1)
				if c.x < 0:
					continue
				var sp := {"kind": entry[0], "cell": org + c, "level": lvl + rng.randi_range(-1, 1)}
				if rng.randf() < 0.12:
					sp["elite"] = true
				rm.spawns.append(sp)


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
