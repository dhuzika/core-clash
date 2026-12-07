class_name Defs
## Ground, object and biome definitions. Ids map to atlas positions made by tools/gen_art.py:
##   ground id N  -> ground.png row N-1 (4 variants)
##   object id N  -> objects.png column N-1 (64x64)

# ================================================================ biomes
const B_OCEAN := 0
const B_FOREST := 1
const B_BEACH := 2
const B_JUNGLE := 3
const B_DESERT := 4
const B_SNOW := 5
const B_HILLS := 6
const B_VOLCANO := 7
const B_CAVE := 8
const B_DUNGEON := 9
# sci-fi world (early game only for now)
const B_COLONY := 10
const B_XENO := 11

const BIOMES := {
	B_OCEAN: {"name": "Ocean", "tier": 0, "color": Color(0.15, 0.32, 0.55)},
	B_FOREST: {"name": "Forest", "tier": 1, "color": Color(0.28, 0.55, 0.22)},
	B_BEACH: {"name": "Beach", "tier": 1, "color": Color(0.9, 0.82, 0.55)},
	B_JUNGLE: {"name": "Jungle", "tier": 2, "color": Color(0.1, 0.4, 0.18)},
	B_DESERT: {"name": "Desert", "tier": 2, "color": Color(0.93, 0.74, 0.4)},
	B_SNOW: {"name": "Snow", "tier": 2, "color": Color(0.92, 0.95, 0.98)},
	B_HILLS: {"name": "Hills", "tier": 3, "color": Color(0.6, 0.6, 0.38)},
	B_VOLCANO: {"name": "Volcano", "tier": 4, "color": Color(0.45, 0.18, 0.12)},
	B_CAVE: {"name": "Cave", "tier": 2, "color": Color(0.3, 0.26, 0.22)},
	B_DUNGEON: {"name": "Dungeon", "tier": 1, "color": Color(0.25, 0.24, 0.3)},
	# sci-fi world: "levels" overrides the tier's level range, "ridge" the mountain-ridge threshold
	B_COLONY: {"name": "Ruined Colony", "tier": 1, "world": "scifi", "levels": Vector2(1, 16), "ridge": 9.0, "color": Color(0.52, 0.46, 0.4)},
	B_XENO: {"name": "Xeno Wilds", "tier": 1, "world": "scifi", "levels": Vector2(14, 30), "ridge": 0.94, "color": Color(0.42, 0.24, 0.55)},
}
const WORLDS := ["medieval", "scifi"]
const WORLD_NAMES := {"medieval": "Medieval World", "scifi": "Sci-fi World"}
# monster level range per tier (tier 4 = volcano)
const TIER_LEVELS := {1: Vector2(1, 25), 2: Vector2(25, 50), 3: Vector2(50, 75), 4: Vector2(70, 100)}

# ================================================================ ground
const G_GRASS := 1
const G_DIRT := 2
const G_SAND := 3
const G_WATER := 4
const G_MOUNTAIN := 5
const G_STONE_FLOOR := 6
const G_WOOD_FLOOR := 7
const G_SHALLOW := 8
const G_JUNGLE_GRASS := 9
const G_MUD := 10
const G_DESERT_SAND := 11
const G_SANDSTONE_FLOOR := 12
const G_SNOW := 13
const G_ICE := 14
const G_DRY_GRASS := 15
const G_ROCK_GROUND := 16
const G_ASH := 17
const G_LAVA := 18
const G_CAVE_FLOOR := 19
const G_CAVE_WALL := 20
const G_BRIDGE := 21
const G_DUNGEON_FLOOR := 22
const G_DUNGEON_WALL := 23
const G_CHASM := 24
const G_BOG := 25
const G_MOSS_FLOOR := 26
const G_RUST_DIRT := 27
const G_PLATING := 28
const G_TOXIC_POOL := 29
const G_XENO_MOSS := 30
const G_XENO_GLOW := 31
const G_XENO_POOL := 32
const G_GREY_SAND := 33
const GROUND_COUNT := 33

const GROUND := {
	G_GRASS: {"name": "grass", "walk": true, "color": Color(0.33, 0.62, 0.26)},
	G_DIRT: {"name": "dirt", "walk": true, "color": Color(0.53, 0.38, 0.25)},
	G_SAND: {"name": "sand", "walk": true, "color": Color(0.86, 0.77, 0.54)},
	G_WATER: {"name": "water", "walk": false, "low": true, "color": Color(0.19, 0.43, 0.72)},
	G_MOUNTAIN: {"name": "mountain", "walk": false, "color": Color(0.38, 0.37, 0.35)},
	G_STONE_FLOOR: {"name": "stone floor", "walk": true, "color": Color(0.55, 0.55, 0.58), "build": "stone_floor"},
	G_WOOD_FLOOR: {"name": "wooden floor", "walk": true, "color": Color(0.66, 0.46, 0.25), "build": "wood_floor"},
	G_SHALLOW: {"name": "shallow water", "walk": true, "color": Color(0.33, 0.6, 0.8)},
	G_JUNGLE_GRASS: {"name": "jungle floor", "walk": true, "color": Color(0.18, 0.48, 0.2)},
	G_MUD: {"name": "mud", "walk": true, "color": Color(0.35, 0.29, 0.2)},
	G_DESERT_SAND: {"name": "desert sand", "walk": true, "color": Color(0.9, 0.76, 0.48)},
	G_SANDSTONE_FLOOR: {"name": "sandstone", "walk": true, "color": Color(0.82, 0.68, 0.47)},
	G_SNOW: {"name": "snow", "walk": true, "color": Color(0.93, 0.95, 0.97)},
	G_ICE: {"name": "ice", "walk": true, "color": Color(0.75, 0.88, 0.95)},
	G_DRY_GRASS: {"name": "dry grass", "walk": true, "color": Color(0.54, 0.6, 0.3)},
	G_ROCK_GROUND: {"name": "rocky ground", "walk": true, "color": Color(0.54, 0.52, 0.47)},
	G_ASH: {"name": "ash", "walk": true, "color": Color(0.29, 0.27, 0.27)},
	G_LAVA: {"name": "lava", "walk": false, "low": true, "color": Color(1.0, 0.45, 0.1)},
	G_CAVE_FLOOR: {"name": "cave floor", "walk": true, "color": Color(0.29, 0.25, 0.22)},
	G_CAVE_WALL: {"name": "cave wall", "walk": false, "color": Color(0.1, 0.09, 0.08)},
	G_BRIDGE: {"name": "bridge", "walk": true, "color": Color(0.6, 0.42, 0.24)},
	# "low": you can see / shoot / glide over it, but not walk on it and a hook can't grab it
	G_DUNGEON_FLOOR: {"name": "flagstones", "walk": true, "color": Color(0.36, 0.35, 0.4)},
	G_DUNGEON_WALL: {"name": "dungeon wall", "walk": false, "high": true, "color": Color(0.13, 0.12, 0.16)},
	G_CHASM: {"name": "chasm", "walk": false, "low": true, "color": Color(0.02, 0.02, 0.03)},
	G_BOG: {"name": "bog", "walk": true, "bog": true, "color": Color(0.27, 0.3, 0.18)},
	G_MOSS_FLOOR: {"name": "mossy stones", "walk": true, "color": Color(0.3, 0.38, 0.28)},
	# sci-fi
	G_RUST_DIRT: {"name": "rusty dirt", "walk": true, "color": Color(0.5, 0.4, 0.33)},
	G_PLATING: {"name": "cracked plating", "walk": true, "color": Color(0.45, 0.47, 0.5)},
	G_TOXIC_POOL: {"name": "toxic sludge", "walk": false, "low": true, "color": Color(0.45, 0.6, 0.15)},
	G_XENO_MOSS: {"name": "xeno moss", "walk": true, "color": Color(0.38, 0.22, 0.5)},
	G_XENO_GLOW: {"name": "glowing growth", "walk": true, "color": Color(0.2, 0.6, 0.6)},
	G_XENO_POOL: {"name": "bioluminescent pool", "walk": false, "low": true, "color": Color(0.15, 0.55, 0.65)},
	G_GREY_SAND: {"name": "grey sand", "walk": true, "color": Color(0.6, 0.58, 0.56)},
}

# ================================================================ objects
const O_TREE := 1
const O_PINE := 2
const O_STUMP := 3
const O_BUSH := 4
const O_BUSH_EMPTY := 5
const O_ROCK := 6
const O_COPPER_ROCK := 7
const O_IRON_ROCK := 8
const O_CACTUS := 9
const O_FLOWERS := 10
const O_TUFT := 11
const O_PEBBLES := 12
const O_WOOD_WALL := 13
const O_STONE_WALL := 14
const O_DOOR := 15
const O_DOOR_OPEN := 16
const O_WORKBENCH := 17
const O_FURNACE := 18
const O_ANVIL := 19
const O_CAMPFIRE := 20
const O_TORCH := 21
const O_PALM := 22
const O_JUNGLE_TREE := 23
const O_FERN := 24
const O_VINE_BUSH := 25
const O_SNOW_PINE := 26
const O_ICE_ROCK := 27
const O_SILVER_ROCK := 28
const O_DEAD_TREE := 29
const O_SANDSTONE_ROCK := 30
const O_GOLD_ROCK := 31
const O_BONES := 32
const O_SHELL := 33
const O_DRIFTWOOD := 34
const O_OBSIDIAN_ROCK := 35
const O_FIRE_CRYSTAL := 36
const O_COAL_ROCK := 37
const O_GEM_ROCK := 38
const O_MUSHROOM := 39
const O_CAVE_ENTRANCE := 40
const O_CAVE_EXIT := 41
const O_CHEST := 42
const O_CHEST_OPEN := 43
const O_TENT := 44
const O_FENCE := 45
const O_RUIN_WALL := 46
const O_SANDSTONE_WALL := 47
const O_CRATE := 48
const O_BOULDER := 49
const O_ANTHILL := 50
const O_OAK_SMALL := 51
const O_BIRCH := 52
const O_OLD_OAK := 53
const O_FALLEN_LOG := 54
const O_MOSSY_ROCK := 55
const O_ROCK_CLUSTER := 56
const O_REEDS := 57
const O_LILY := 58
const O_SAPLING := 59
const O_WEB := 60
const O_EGG_SAC := 61
const O_DEN := 62
const O_BEAR_CAVE := 63
const O_TOTEM := 64
const O_WATCHTOWER := 65
const O_GRAVE := 66
const O_FAIRY_STONE := 67
const O_STATUE := 68
const O_WELL := 69
const O_CROPS := 70
const O_SCARECROW := 71
const O_WAGON := 72
const O_BARREL := 73
const O_LOGPILE := 74
const O_ASHPIT := 75
const O_LOG_SEAT := 76
const O_RACK := 77
const O_RUBBLE := 78
const O_GOO := 79
const O_FLOWERS2 := 80
const O_QUEEN_MOUND := 81
const O_SLIME_TRAP := 82
const O_SPIKE_TRAP := 83
const O_TRIPWIRE := 84
const O_WEB_TRAP := 85
const O_BARRICADE := 86
const O_BONE_LURE := 87
const O_COIN_LURE := 88
const O_MEAT_BAIT := 89
const O_ALCHEMY_TABLE := 90
const O_DUNGEON_ENTRANCE := 91
const O_DUNGEON_EXIT := 92
const O_DCHEST := 93
const O_DCHEST_RICH := 94
const O_BOSS_CHEST := 95
const O_LOCKED_DOOR := 96
const O_DOOR_UNLOCKED := 97
const O_CRACKED_WALL := 98
const O_ROTTEN_BARRICADE := 99
const O_PIT := 100
const O_PIT_ROPED := 101
const O_ROPE_UP := 102
const O_SPIKE_PLATE := 103
const O_SPIKE_PLATE_UP := 104
const O_ARROW_TRAP := 105
const O_VENT := 106
const O_BRAZIER := 107
const O_PILLAR := 108
const O_COFFIN := 109
const O_COFFIN_OPEN := 110
const O_BOOKSHELF := 111
const O_SHRINE := 112
const O_SHRINE_USED := 113
const O_PORTAL := 114
const O_URN := 115
const O_SKULL_PILE := 116
const O_ARROW_TOWER := 117
const O_BALLISTA := 118
const O_STONE_THROWER := 119
const O_FLAME_BRAZIER := 120
const O_TAR_PIT := 121
const O_WATCH_BELL := 122
const O_PALISADE := 123
const O_TRICK_CHEST := 124
const O_CORE := 125
const O_IRON_WALL := 126
const O_FROST_TOWER := 127
const O_VENOM_TOWER := 128
const O_STORM_SPIRE := 129
const O_MENDING_TOTEM := 130
const O_BLAST_MINE := 131
const O_BEAR_TRAP := 132
const O_FIRE_GRATE := 133
const O_IRON_DOOR := 134
const O_IRON_DOOR_OPEN := 135
# sci-fi world
const O_SCRAP_PILE := 136
const O_CONCRETE := 137
const O_TERMINAL := 138
const O_WRECK := 139
const O_DOME_WALL := 140
const O_LAMP_POST := 141
const O_DEBRIS := 142
const O_GLOWCAP := 143
const O_SPINE_TREE := 144
const O_XENO_CRYSTAL := 145
const O_POD_PLANT := 146
const O_XENO_TUFT := 147
const O_SUPPLY_CRATE := 148
const O_SUPPLY_CRATE_OPEN := 149
const O_HIVE_MOUND := 150
const O_DRONE_HUB := 151
const O_ESCAPE_POD := 152
const O_BUNKER_WALL := 153
const O_SANDBAGS := 154
const O_COMMAND_CONSOLE := 155
const O_CONSOLE_OFF := 156
const O_SUPPLY_CRATE_RICH := 157
const O_UFO := 158
const O_UFO_DEAD := 159
const O_UFO_HULL := 160
# sci-fi world rework: things to gather, sealed armories, chitin walls
const O_PALLETS := 161
const O_MUTANT_TREE := 162
const O_CARGO := 163
const O_BROKEN_MECH := 164
const O_GENERATOR := 165
const O_PLANTER := 166
const O_CARCASS := 167
const O_PSI_BLOOM := 168
const O_ARMORY_SEALED := 169
const O_ARMORY := 170
const O_ARMORY_OPEN := 171
const O_CHITIN_WALL := 172
const O_TREASURE_SEALED := 173
const O_LAIR_CHEST := 174
const O_CASTLE_TOWER := 175
const O_BANNER := 176
const O_CAULDRON := 177
const O_THRONE := 178
const O_STAKE_WALL := 179
const O_SCRAP_WALL := 180
const O_COMMS_DISH := 181
const O_MINE_ENTRANCE := 182
const OBJECT_COUNT := 182

# block:    can't walk through
# harvest:  right-click to gather. tool "" = bare hands. becomes = object left behind (0 = nothing)
#           regrow = seconds until it turns back into the original
# build:    item returned when the player dismantles it (shift + right-click)
# use:      right-click swaps to this object (doors)
# deco:     decoration that building can overwrite
# cave:     "enter" / "exit" — right-click to go underground / back up
# chest:    right-click to loot
const OBJECTS := {
	O_TREE: {"name": "oak tree", "block": true, "color": Color(0.18, 0.42, 0.17),
		"harvest": {"tool": "axe", "time": 2.0, "drops": [["wood", 2, 4]], "becomes": O_STUMP, "regrow": 240.0}},
	O_PINE: {"name": "pine tree", "block": true, "color": Color(0.14, 0.36, 0.2),
		"harvest": {"tool": "axe", "time": 2.4, "drops": [["wood", 3, 5]], "becomes": O_STUMP, "regrow": 300.0}},
	O_STUMP: {"name": "tree stump", "block": false, "deco": true},
	O_BUSH: {"name": "berry bush", "block": true, "color": Color(0.22, 0.5, 0.2),
		"harvest": {"tool": "", "time": 0.8, "drops": [["berries", 2, 4]], "becomes": O_BUSH_EMPTY, "regrow": 150.0}},
	O_BUSH_EMPTY: {"name": "bush", "block": true, "color": Color(0.22, 0.5, 0.2),
		"harvest": {"tool": "axe", "time": 1.0, "drops": [["wood", 1, 1]], "becomes": 0}},
	O_ROCK: {"name": "rock", "block": true, "color": Color(0.52, 0.51, 0.49),
		"harvest": {"tool": "pickaxe", "time": 2.5, "drops": [["stone", 2, 4]], "becomes": O_PEBBLES}},
	O_COPPER_ROCK: {"name": "copper vein", "block": true, "color": Color(0.75, 0.45, 0.25),
		"harvest": {"tool": "pickaxe", "time": 3.0, "drops": [["copper_ore", 2, 3], ["stone", 0, 1]], "becomes": O_PEBBLES}},
	O_IRON_ROCK: {"name": "iron vein", "block": true, "color": Color(0.7, 0.6, 0.52),
		"harvest": {"tool": "pickaxe", "time": 3.6, "drops": [["iron_ore", 2, 3], ["stone", 0, 1]], "becomes": O_PEBBLES}},
	O_CACTUS: {"name": "cactus", "block": true, "color": Color(0.3, 0.6, 0.28)},
	O_FLOWERS: {"name": "flowers", "block": false, "deco": true},
	O_TUFT: {"name": "grass", "block": false, "deco": true},
	O_PEBBLES: {"name": "pebbles", "block": false, "deco": true},
	O_WOOD_WALL: {"hp": 220.0, "name": "wooden wall", "block": true, "build": "wood_wall", "color": Color(0.55, 0.36, 0.19)},
	O_STONE_WALL: {"hp": 450.0, "name": "stone wall", "block": true, "build": "stone_wall", "color": Color(0.6, 0.6, 0.64)},
	O_DOOR: {"hp": 350.0, "name": "door (closed)", "block": true, "build": "door", "use": O_DOOR_OPEN, "color": Color(0.45, 0.29, 0.16)},
	O_DOOR_OPEN: {"hp": 350.0, "name": "door (open)", "block": false, "build": "door", "use": O_DOOR, "color": Color(0.45, 0.29, 0.16)},
	O_WORKBENCH: {"hp": 150.0, "name": "workbench", "block": true, "build": "workbench", "station": "workbench", "color": Color(0.6, 0.42, 0.24)},
	O_FURNACE: {"hp": 200.0, "name": "furnace", "block": true, "build": "furnace", "station": "furnace", "light": 0.8, "color": Color(0.5, 0.5, 0.54)},
	O_ANVIL: {"hp": 250.0, "name": "anvil", "block": true, "build": "anvil", "station": "anvil", "color": Color(0.3, 0.3, 0.34)},
	O_CAMPFIRE: {"hp": 100.0, "name": "campfire", "block": true, "build": "campfire", "station": "campfire", "light": 1.4, "color": Color(0.9, 0.5, 0.2)},
	O_TORCH: {"hp": 40.0, "name": "torch", "block": false, "build": "torch", "light": 1.0, "color": Color(0.9, 0.7, 0.3)},
	O_PALM: {"name": "palm tree", "block": true, "color": Color(0.3, 0.55, 0.25),
		"harvest": {"tool": "axe", "time": 1.8, "drops": [["wood", 2, 3]], "becomes": O_STUMP, "regrow": 240.0}},
	O_JUNGLE_TREE: {"name": "giant jungle tree", "block": true, "color": Color(0.08, 0.3, 0.12),
		"harvest": {"tool": "axe", "time": 3.5, "drops": [["hardwood", 2, 4], ["vine", 0, 2]], "becomes": O_STUMP, "regrow": 360.0}},
	O_FERN: {"name": "fern", "block": false, "deco": true},
	O_VINE_BUSH: {"name": "vine bush", "block": true, "color": Color(0.12, 0.4, 0.16),
		"harvest": {"tool": "", "time": 1.0, "drops": [["vine", 1, 3]], "becomes": O_FERN, "regrow": 200.0}},
	O_SNOW_PINE: {"name": "snowy pine", "block": true, "color": Color(0.55, 0.7, 0.6),
		"harvest": {"tool": "axe", "time": 2.6, "drops": [["wood", 3, 5]], "becomes": O_STUMP, "regrow": 320.0}},
	O_ICE_ROCK: {"name": "ice boulder", "block": true, "color": Color(0.65, 0.82, 0.92),
		"harvest": {"tool": "pickaxe", "time": 2.0, "drops": [["stone", 1, 2]], "becomes": 0}},
	O_SILVER_ROCK: {"name": "silver vein", "block": true, "color": Color(0.78, 0.8, 0.86),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["silver_ore", 2, 3], ["stone", 0, 1]], "becomes": O_PEBBLES}},
	O_DEAD_TREE: {"name": "dead tree", "block": true, "color": Color(0.4, 0.35, 0.3),
		"harvest": {"tool": "axe", "time": 1.5, "drops": [["wood", 1, 2]], "becomes": 0}},
	O_SANDSTONE_ROCK: {"name": "sandstone rock", "block": true, "color": Color(0.78, 0.6, 0.38),
		"harvest": {"tool": "pickaxe", "time": 2.2, "drops": [["sandstone", 2, 4]], "becomes": O_PEBBLES}},
	O_GOLD_ROCK: {"name": "gold vein", "block": true, "color": Color(0.9, 0.72, 0.2),
		"harvest": {"tool": "pickaxe", "time": 4.5, "drops": [["gold_ore", 1, 3], ["stone", 0, 1]], "becomes": O_PEBBLES}},
	O_BONES: {"name": "old bones", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.6, "drops": [["bone", 1, 2]], "becomes": 0}},
	O_SHELL: {"name": "seashell", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.4, "drops": [["shell", 1, 1]], "becomes": 0}},
	O_DRIFTWOOD: {"name": "driftwood", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.8, "drops": [["wood", 1, 2]], "becomes": 0}},
	O_OBSIDIAN_ROCK: {"name": "obsidian", "block": true, "color": Color(0.2, 0.15, 0.25),
		"harvest": {"tool": "pickaxe", "time": 5.0, "drops": [["obsidian", 1, 3]], "becomes": O_PEBBLES}},
	O_FIRE_CRYSTAL: {"name": "fire crystal", "block": true, "light": 0.8, "color": Color(1.0, 0.45, 0.2),
		"harvest": {"tool": "pickaxe", "time": 3.0, "drops": [["fire_crystal", 1, 2]], "becomes": 0}},
	O_COAL_ROCK: {"name": "coal vein", "block": true, "color": Color(0.2, 0.2, 0.2),
		"harvest": {"tool": "pickaxe", "time": 3.0, "drops": [["coal", 2, 4]], "becomes": O_PEBBLES}},
	O_GEM_ROCK: {"name": "gem vein", "block": true, "color": Color(0.6, 0.3, 0.85),
		"harvest": {"tool": "pickaxe", "time": 5.0, "drops": [["gem", 1, 2], ["stone", 1, 1]], "becomes": O_PEBBLES}},
	O_MUSHROOM: {"name": "mushrooms", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.5, "drops": [["mushroom", 1, 2]], "becomes": 0, "regrow": 180.0}},
	O_CAVE_ENTRANCE: {"name": "cave entrance", "block": true, "cave": "enter", "color": Color(0.05, 0.04, 0.04)},
	O_CAVE_EXIT: {"name": "ladder up", "block": false, "cave": "exit", "light": 0.7, "color": Color(0.9, 0.85, 0.6)},
	O_CHEST: {"name": "chest", "block": true, "chest": true, "color": Color(0.85, 0.65, 0.2)},
	O_CHEST_OPEN: {"name": "empty chest", "block": true, "color": Color(0.5, 0.35, 0.2)},
	O_TENT: {"name": "tent", "block": true, "color": Color(0.75, 0.68, 0.5)},
	O_FENCE: {"name": "fence", "block": true, "color": Color(0.5, 0.33, 0.18)},
	O_RUIN_WALL: {"name": "ruined wall", "block": true, "color": Color(0.5, 0.5, 0.52)},
	O_SANDSTONE_WALL: {"name": "sandstone wall", "block": true, "color": Color(0.8, 0.66, 0.44)},
	O_CRATE: {"name": "crate", "block": true, "color": Color(0.6, 0.42, 0.24),
		"harvest": {"tool": "", "time": 1.0, "drops": [["wood", 1, 3]], "becomes": 0}},
	O_BOULDER: {"name": "boulder", "block": true, "color": Color(0.5, 0.48, 0.45)},
	O_ANTHILL: {"name": "anthill", "block": true, "color": Color(0.55, 0.35, 0.2)},
	O_OAK_SMALL: {"name": "young oak", "block": true, "color": Color(0.22, 0.48, 0.2),
		"harvest": {"tool": "axe", "time": 1.2, "drops": [["wood", 1, 2]], "becomes": O_SAPLING, "regrow": 200.0}},
	O_BIRCH: {"name": "birch tree", "block": true, "color": Color(0.45, 0.62, 0.3),
		"harvest": {"tool": "axe", "time": 1.8, "drops": [["wood", 2, 3]], "becomes": O_STUMP, "regrow": 260.0}},
	O_OLD_OAK: {"name": "ancient oak", "block": true, "color": Color(0.12, 0.35, 0.14),
		"harvest": {"tool": "axe", "time": 5.0, "drops": [["wood", 6, 10], ["hardwood", 1, 2]], "becomes": O_STUMP, "regrow": 600.0}},
	O_FALLEN_LOG: {"name": "fallen log", "block": true, "color": Color(0.4, 0.28, 0.16),
		"harvest": {"tool": "axe", "time": 2.0, "drops": [["wood", 3, 5]], "becomes": 0}},
	O_MOSSY_ROCK: {"name": "mossy rock", "block": true, "color": Color(0.42, 0.5, 0.38),
		"harvest": {"tool": "pickaxe", "time": 2.5, "drops": [["stone", 2, 4]], "becomes": O_PEBBLES}},
	O_ROCK_CLUSTER: {"name": "stones", "block": false, "deco": true,
		"harvest": {"tool": "pickaxe", "time": 1.4, "drops": [["stone", 1, 3]], "becomes": 0}},
	O_REEDS: {"name": "reeds", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.5, "drops": [["vine", 1, 1]], "becomes": 0, "regrow": 180.0}},
	O_LILY: {"name": "lily pads", "block": false, "deco": true},
	O_SAPLING: {"name": "sapling", "block": false, "deco": true},
	O_WEB: {"name": "spider web", "block": false, "web": true, "color": Color(0.85, 0.85, 0.9),
		"harvest": {"tool": "", "time": 0.6, "drops": [], "becomes": 0}},
	O_EGG_SAC: {"name": "spider egg sac", "block": true, "nest": true, "color": Color(0.9, 0.88, 0.8),
		"harvest": {"tool": "", "time": 3.5, "drops": [], "loot": true, "xp": 60, "becomes": O_WEB}},
	O_DEN: {"name": "wolf den", "block": true, "nest": true, "color": Color(0.35, 0.33, 0.3),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["hide", 1, 3]], "loot": true, "xp": 60, "becomes": O_RUBBLE}},
	O_BEAR_CAVE: {"name": "bear cave", "block": true, "nest": true, "color": Color(0.3, 0.3, 0.28),
		"harvest": {"tool": "pickaxe", "time": 5.0, "drops": [["stone", 3, 6]], "loot": true, "xp": 90, "becomes": O_RUBBLE}},
	O_TOTEM: {"name": "goblin totem", "block": true, "nest": true, "color": Color(0.7, 0.4, 0.2),
		"harvest": {"tool": "axe", "time": 3.0, "drops": [["wood", 2, 4]], "loot": true, "xp": 80, "becomes": O_RUBBLE}},
	O_WATCHTOWER: {"name": "watchtower", "block": true, "color": Color(0.5, 0.33, 0.18)},
	O_GRAVE: {"name": "gravestone", "block": true, "color": Color(0.55, 0.55, 0.58)},
	O_FAIRY_STONE: {"name": "fairy stone", "block": true, "nest": true, "light": 0.9, "color": Color(0.6, 0.95, 0.85),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["gem", 1, 1]], "loot": true, "xp": 80, "becomes": O_RUBBLE}},
	O_STATUE: {"name": "old statue", "block": true, "color": Color(0.6, 0.6, 0.64)},
	O_WELL: {"name": "well", "block": true, "color": Color(0.45, 0.45, 0.5)},
	O_CROPS: {"name": "wild wheat", "block": false, "deco": true, "color": Color(0.8, 0.72, 0.35),
		"harvest": {"tool": "", "time": 0.8, "drops": [["berries", 1, 2]], "becomes": O_TUFT, "regrow": 240.0}},
	O_SCARECROW: {"name": "scarecrow", "block": true, "color": Color(0.6, 0.5, 0.3)},
	O_WAGON: {"name": "broken wagon", "block": true, "color": Color(0.5, 0.33, 0.18),
		"harvest": {"tool": "axe", "time": 3.0, "drops": [["wood", 4, 7]], "becomes": O_RUBBLE}},
	O_BARREL: {"name": "barrel", "block": true, "color": Color(0.5, 0.33, 0.18),
		"harvest": {"tool": "", "time": 1.0, "drops": [["wood", 1, 2], ["lesser_heal_potion", 0, 1], ["berries", 0, 3]], "becomes": 0}},
	O_LOGPILE: {"name": "log pile", "block": true, "color": Color(0.7, 0.55, 0.35),
		"harvest": {"tool": "", "time": 2.0, "drops": [["wood", 4, 8]], "becomes": 0}},
	O_ASHPIT: {"name": "old fire pit", "block": false, "deco": true},
	O_LOG_SEAT: {"name": "log seat", "block": false, "deco": true},
	O_RACK: {"name": "drying rack", "block": true, "color": Color(0.55, 0.4, 0.25),
		"harvest": {"tool": "", "time": 1.2, "drops": [["hide", 1, 2]], "becomes": 0}},
	O_RUBBLE: {"name": "rubble", "block": false, "deco": true},
	O_GOO: {"name": "slime goo", "block": false, "deco": true,
		"harvest": {"tool": "", "time": 0.5, "drops": [["gel", 1, 2]], "becomes": 0, "regrow": 180.0}},
	O_FLOWERS2: {"name": "wildflowers", "block": false, "deco": true},
	O_QUEEN_MOUND: {"name": "ant queen's mound", "block": true, "nest": true, "color": Color(0.55, 0.38, 0.25),
		"harvest": {"tool": "pickaxe", "time": 5.0, "drops": [["stone", 2, 4]], "loot": true, "xp": 80, "becomes": O_RUBBLE}},
	# ---- traps + lures you can build (trap effects hit monsters; in raids: the other player)
	O_SLIME_TRAP: {"hp": 110.0, "name": "slime puddle", "block": false, "build": "slime_trap", "trap": {"slip": 0.5}, "color": Color(0.4, 0.9, 0.5)},
	O_SPIKE_TRAP: {"hp": 140.0, "name": "spike trap", "block": false, "build": "spike_trap", "trap": {"damage": 22.0, "slow": 1.5}, "color": Color(0.6, 0.45, 0.3)},
	O_TRIPWIRE: {"hp": 80.0, "name": "tripwire", "block": false, "build": "tripwire", "trap": {"stun": 2.0, "consume": true}, "color": Color(0.6, 0.5, 0.35)},
	O_WEB_TRAP: {"hp": 80.0, "name": "web trap", "block": false, "build": "web_trap", "trap": {"slow": 4.0, "consume": true}, "color": Color(0.9, 0.9, 0.95)},
	O_BARRICADE: {"hp": 550.0, "name": "spiked barricade", "block": true, "build": "barricade", "thorns": 10.0, "color": Color(0.6, 0.4, 0.22)},
	O_BONE_LURE: {"hp": 40.0, "name": "bone lure", "block": false, "build": "bone_lure", "lure": ["skeleton", "skeleton_archer", "zombie", "wolf", "dire_wolf", "black_bear", "skeleton_warrior", "ghoul", "giant_rat"], "color": Color(0.9, 0.88, 0.8)},
	O_COIN_LURE: {"hp": 40.0, "name": "coin pouch lure", "block": false, "build": "coin_lure", "lure": ["bandit", "bandit_archer", "bandit_chief", "goblin", "goblin_archer", "goblin_shaman", "goblin_brute", "kobold", "kobold_trapper", "kobold_sapper"], "color": Color(0.9, 0.75, 0.25)},
	O_ALCHEMY_TABLE: {"hp": 150.0, "name": "alchemy table", "block": true, "build": "alchemy_table", "station": "alchemy_table", "color": Color(0.55, 0.4, 0.6)},
	# ---- defenses you build (DefenseManager fires them). dmg grows with your level ("lvl" per level)
	O_ARROW_TOWER: {"hp": 350.0, "name": "arrow tower", "block": true, "build": "arrow_tower", "color": Color(0.55, 0.4, 0.25),
		"defense": {"type": "arrow", "range": 260.0, "cd": 0.9, "dmg": 12.0, "lvl": 1.5}},
	O_BALLISTA: {"hp": 650.0, "name": "ballista", "block": true, "build": "ballista", "color": Color(0.5, 0.35, 0.2),
		"defense": {"type": "bolt", "range": 360.0, "cd": 2.8, "dmg": 34.0, "lvl": 3.4}},
	O_STONE_THROWER: {"hp": 650.0, "name": "stone thrower", "block": true, "build": "stone_thrower", "color": Color(0.5, 0.4, 0.3),
		"defense": {"type": "lob", "range": 350.0, "min": 90.0, "cd": 3.8, "dmg": 26.0, "lvl": 2.8, "radius": 64.0}},
	O_FLAME_BRAZIER: {"hp": 500.0, "name": "flame brazier", "block": true, "build": "flame_brazier", "light": 1.2, "color": Color(1.0, 0.5, 0.2),
		"defense": {"type": "flame", "range": 72.0, "cd": 1.2, "dmg": 8.0, "lvl": 1.0, "burn": 4.0}},
	O_TAR_PIT: {"hp": 150.0, "name": "tar pit", "block": false, "build": "tar_pit", "trap": {"slow": 4.0}, "color": Color(0.12, 0.1, 0.1)},
	O_WATCH_BELL: {"hp": 350.0, "name": "watch bell", "block": true, "build": "watch_bell", "color": Color(0.8, 0.65, 0.3),
		"defense": {"type": "bell", "range": 320.0, "cd": 25.0}},
	O_CORE: {"name": "core", "block": true, "build": "core", "core": true, "hp": 4000.0, "light": 1.6, "color": Color(0.4, 0.9, 1.0)},
	O_TRICK_CHEST: {"hp": 60.0, "name": "chest", "block": true, "build": "trick_chest", "lure": ["*"], "color": Color(0.85, 0.65, 0.2),
		"defense": {"type": "trick", "range": 40.0, "cd": 0.3, "dmg": 20.0, "lvl": 2.0}},
	O_PALISADE: {"hp": 700.0, "name": "palisade", "block": true, "build": "palisade", "thorns": 14.0, "color": Color(0.55, 0.38, 0.2)},
	# ---- stronger defenses
	O_IRON_WALL: {"hp": 1000.0, "name": "iron-bound wall", "block": true, "build": "iron_wall", "color": Color(0.45, 0.47, 0.52)},
	O_FROST_TOWER: {"hp": 380.0, "name": "frost tower", "block": true, "build": "frost_tower", "light": 0.5, "color": Color(0.55, 0.8, 1.0),
		"defense": {"type": "frost", "range": 250.0, "cd": 1.6, "dmg": 8.0, "lvl": 1.0, "slow": 2.0}},
	O_VENOM_TOWER: {"hp": 380.0, "name": "venom spitter", "block": true, "build": "venom_tower", "color": Color(0.45, 0.8, 0.3),
		"defense": {"type": "venom", "range": 240.0, "cd": 1.4, "dmg": 6.0, "lvl": 0.8}},
	O_STORM_SPIRE: {"hp": 420.0, "name": "storm spire", "block": true, "build": "storm_spire", "light": 0.8, "color": Color(0.6, 0.6, 1.0),
		"defense": {"type": "zap", "range": 210.0, "cd": 2.6, "dmg": 16.0, "lvl": 1.6, "chain": 3}},
	O_MENDING_TOTEM: {"hp": 400.0, "name": "mending totem", "block": true, "build": "mending_totem", "light": 0.6, "color": Color(0.5, 1.0, 0.6),
		"defense": {"type": "mend", "range": 200.0, "cd": 3.0, "dmg": 40.0, "lvl": 2.0}},
	O_BLAST_MINE: {"hp": 60.0, "name": "blast mine", "block": false, "build": "blast_mine", "trap": {"damage": 34.0, "blast": 60.0, "consume": true}, "color": Color(0.35, 0.33, 0.3)},
	O_BEAR_TRAP: {"hp": 120.0, "name": "bear trap", "block": false, "build": "bear_trap", "trap": {"damage": 10.0, "root": 2.5, "consume": true}, "color": Color(0.5, 0.5, 0.55)},
	O_FIRE_GRATE: {"hp": 160.0, "name": "fire grate", "block": false, "build": "fire_grate", "trap": {"burn": 5.0}, "light": 0.4, "color": Color(0.9, 0.4, 0.15)},
	O_IRON_DOOR: {"hp": 800.0, "name": "iron door (closed)", "block": true, "build": "iron_door", "use": O_IRON_DOOR_OPEN, "color": Color(0.42, 0.42, 0.46)},
	O_IRON_DOOR_OPEN: {"hp": 800.0, "name": "iron door (open)", "block": false, "build": "iron_door", "use": O_IRON_DOOR, "color": Color(0.42, 0.42, 0.46)},
	# ---- sci-fi world: Ruined Colony
	O_SCRAP_PILE: {"name": "scrap pile", "block": true, "color": Color(0.55, 0.5, 0.45),
		"harvest": {"tool": "pickaxe", "time": 2.4, "drops": [["scrap_metal", 2, 4], ["iron_ore", 0, 1]], "becomes": O_DEBRIS}},
	O_CONCRETE: {"name": "concrete rubble", "block": true, "color": Color(0.62, 0.62, 0.6),
		"harvest": {"tool": "pickaxe", "time": 2.5, "drops": [["stone", 2, 4]], "becomes": O_DEBRIS}},
	O_TERMINAL: {"name": "dead terminal", "block": true, "color": Color(0.3, 0.34, 0.4),
		"harvest": {"tool": "", "time": 2.0, "drops": [["circuit_board", 1, 2], ["scrap_metal", 0, 1]], "becomes": O_DEBRIS}},
	O_WRECK: {"name": "wrecked rover", "block": true, "color": Color(0.5, 0.42, 0.36),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["scrap_metal", 4, 7], ["circuit_board", 0, 2], ["copper_ore", 1, 2]], "becomes": O_DEBRIS}},
	O_DOME_WALL: {"name": "broken dome wall", "block": true, "color": Color(0.7, 0.72, 0.75)},
	O_LAMP_POST: {"name": "flickering lamp", "block": true, "light": 0.7, "color": Color(0.6, 0.62, 0.66)},
	O_DEBRIS: {"name": "debris", "block": false, "deco": true},
	# ---- sci-fi world: Xeno Wilds
	O_GLOWCAP: {"name": "glowcap", "block": true, "light": 0.5, "color": Color(0.3, 0.75, 0.8),
		"harvest": {"tool": "axe", "time": 2.2, "drops": [["wood", 2, 4], ["glow_spore", 0, 2]], "becomes": O_XENO_TUFT, "regrow": 260.0}},
	O_SPINE_TREE: {"name": "spine tree", "block": true, "color": Color(0.45, 0.25, 0.5),
		"harvest": {"tool": "axe", "time": 2.6, "drops": [["wood", 3, 5]], "becomes": O_XENO_TUFT, "regrow": 300.0}},
	O_XENO_CRYSTAL: {"name": "xeno crystal", "block": true, "light": 0.6, "color": Color(0.7, 0.4, 1.0),
		"harvest": {"tool": "pickaxe", "time": 3.5, "drops": [["xeno_crystal", 1, 2], ["stone", 1, 2]], "becomes": O_PEBBLES}},
	O_POD_PLANT: {"name": "pod plant", "block": true, "color": Color(0.35, 0.65, 0.4),
		"harvest": {"tool": "", "time": 1.0, "drops": [["bio_gel", 1, 3]], "becomes": O_XENO_TUFT, "regrow": 180.0}},
	O_XENO_TUFT: {"name": "xeno sprouts", "block": false, "deco": true},
	# ---- sci-fi points of interest
	O_SUPPLY_CRATE: {"name": "supply crate", "block": true, "chest": true, "scrate": true, "light": 0.3, "color": Color(0.35, 0.6, 0.75)},
	O_SUPPLY_CRATE_OPEN: {"name": "empty supply crate", "block": true, "color": Color(0.3, 0.4, 0.45)},
	O_HIVE_MOUND: {"name": "hive mound", "block": true, "nest": true, "unseals": true, "light": 0.4, "color": Color(0.55, 0.5, 0.25),
		"harvest": {"tool": "pickaxe", "time": 5.0, "drops": [["chitin_plate", 2, 4], ["acid_gland", 0, 2]], "loot": true, "xp": 120, "becomes": O_RUBBLE}},
	O_DRONE_HUB: {"name": "drone hub", "block": true, "nest": true, "light": 0.5, "color": Color(0.5, 0.55, 0.6),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["scrap_metal", 3, 6], ["power_cell", 1, 2], ["circuit_board", 1, 2]], "loot": true, "xp": 80, "becomes": O_DEBRIS}},
	O_ESCAPE_POD: {"name": "crashed escape pod", "block": true, "light": 0.3, "color": Color(0.75, 0.75, 0.8)},
	# ---- military bases (the sci-fi "dungeons" of the Ruined Colony)
	O_BUNKER_WALL: {"name": "bunker wall", "block": true, "color": Color(0.55, 0.56, 0.52)},
	O_SANDBAGS: {"name": "sandbags", "block": true, "color": Color(0.65, 0.58, 0.42)},
	O_COMMAND_CONSOLE: {"name": "command console", "block": true, "nest": true, "unseals": true, "light": 0.6, "color": Color(0.3, 0.6, 0.8),
		"harvest": {"tool": "", "time": 4.0, "drops": [["power_cell", 2, 3], ["circuit_board", 2, 4]], "loot": true, "xp": 150, "becomes": O_CONSOLE_OFF}},
	O_CONSOLE_OFF: {"name": "hacked console", "block": true, "color": Color(0.25, 0.3, 0.35)},
	O_SUPPLY_CRATE_RICH: {"name": "military supply crate", "block": true, "chest": true, "scrate": true, "rich": true, "light": 0.5, "color": Color(0.85, 0.7, 0.25)},
	# ---- crashed UFOs (the Xeno Wilds): right click wakes the crew
	O_UFO: {"name": "crashed UFO", "block": true, "ufo": true, "light": 1.0, "color": Color(0.6, 0.9, 0.8)},
	O_UFO_DEAD: {"name": "silent UFO", "block": true, "color": Color(0.4, 0.45, 0.45)},
	O_UFO_HULL: {"name": "UFO hull plating", "block": true, "color": Color(0.6, 0.65, 0.7),
		"harvest": {"tool": "pickaxe", "time": 3.0, "drops": [["alien_alloy", 1, 2], ["scrap_metal", 1, 2]], "becomes": O_DEBRIS}},
	# ---- sci-fi rework: colony districts (wood, fiber, motors, power) and xeno finds
	O_PALLETS: {"name": "wooden pallets", "block": true, "color": Color(0.62, 0.46, 0.28),
		"harvest": {"tool": "axe", "time": 1.8, "drops": [["wood", 3, 5]], "becomes": O_DEBRIS}},
	O_MUTANT_TREE: {"name": "mutant tree", "block": true, "color": Color(0.36, 0.48, 0.22),
		"harvest": {"tool": "axe", "time": 2.4, "drops": [["wood", 3, 5], ["glow_spore", 0, 1]], "becomes": O_STUMP, "regrow": 300.0}},
	O_CARGO: {"name": "cargo container", "block": true, "color": Color(0.7, 0.36, 0.24),
		"harvest": {"tool": "pickaxe", "time": 3.5, "drops": [["synth_fiber", 2, 4], ["scrap_metal", 1, 3], ["power_cell", 0, 1]], "becomes": O_DEBRIS}},
	O_BROKEN_MECH: {"name": "broken loader mech", "block": true, "color": Color(0.8, 0.62, 0.2),
		"harvest": {"tool": "pickaxe", "time": 4.0, "drops": [["servo_motor", 1, 2], ["scrap_metal", 2, 4], ["circuit_board", 0, 1]], "becomes": O_DEBRIS}},
	O_GENERATOR: {"name": "old generator", "block": true, "light": 0.35, "color": Color(0.45, 0.52, 0.4),
		"harvest": {"tool": "", "time": 3.0, "drops": [["power_cell", 1, 2], ["circuit_board", 0, 1]], "becomes": O_DEBRIS}},
	O_PLANTER: {"name": "overgrown planter", "block": true, "color": Color(0.4, 0.6, 0.3),
		"harvest": {"tool": "", "time": 1.2, "drops": [["bio_gel", 1, 2], ["wood", 0, 1]], "becomes": O_DEBRIS, "regrow": 200.0}},
	O_CARCASS: {"name": "giant carcass", "block": true, "color": Color(0.8, 0.76, 0.66),
		"harvest": {"tool": "pickaxe", "time": 3.5, "drops": [["chitin_plate", 1, 3], ["xeno_hide", 1, 2], ["acid_gland", 0, 1]], "becomes": O_XENO_TUFT}},
	O_PSI_BLOOM: {"name": "psi bloom", "block": true, "light": 0.55, "color": Color(0.85, 0.5, 0.95),
		"harvest": {"tool": "", "time": 1.4, "drops": [["psi_membrane", 0, 1], ["glow_spore", 1, 2]], "becomes": O_XENO_TUFT, "regrow": 240.0}},
	# ---- sealed armories: open when the base's core (command console / hive heart) is taken
	O_ARMORY_SEALED: {"name": "sealed armory", "block": true, "sealed": true, "light": 0.4, "color": Color(0.7, 0.2, 0.2)},
	O_ARMORY: {"name": "armory locker", "block": true, "chest": true, "scrate": true, "armory": true, "light": 0.6, "color": Color(0.3, 0.9, 0.5)},
	O_ARMORY_OPEN: {"name": "empty armory locker", "block": true, "color": Color(0.32, 0.36, 0.34)},
	O_CHITIN_WALL: {"name": "chitin wall", "block": true, "color": Color(0.48, 0.42, 0.22)},
	# ---- champion lairs: the hoard is locked until the lair's champion falls
	O_TREASURE_SEALED: {"name": "locked hoard", "block": true, "sealed": true, "light": 0.4, "color": Color(0.8, 0.6, 0.2),
		"sealed_hint": "Chained shut: defeat this lair's champion and it opens.",
		"sealed_msg": "Chained shut. Defeat the champion that guards this lair and the chains fall away."},
	O_LAIR_CHEST: {"name": "champion's hoard", "block": true, "chest": true, "lair": true, "light": 0.8, "color": Color(1.0, 0.8, 0.3)},
	# ---- constructions
	O_CASTLE_TOWER: {"name": "castle tower", "block": true, "color": Color(0.55, 0.55, 0.6)},
	O_BANNER: {"name": "banner", "block": false, "deco": true, "color": Color(0.7, 0.2, 0.2)},
	O_CAULDRON: {"name": "bubbling cauldron", "block": true, "light": 0.6, "color": Color(0.4, 0.9, 0.3)},
	O_THRONE: {"name": "throne", "block": true, "color": Color(0.7, 0.55, 0.2)},
	O_STAKE_WALL: {"name": "stake wall", "block": true, "color": Color(0.5, 0.35, 0.2)},
	O_SCRAP_WALL: {"name": "scrap barricade", "block": true, "color": Color(0.45, 0.42, 0.38)},
	O_COMMS_DISH: {"name": "comms dish", "block": true, "light": 0.3, "color": Color(0.7, 0.72, 0.75)},
	O_MINE_ENTRANCE: {"name": "old mine shaft", "block": true, "color": Color(0.35, 0.25, 0.15)},
	# ---- dungeons
	O_DUNGEON_ENTRANCE: {"name": "dungeon entrance", "block": true, "dungeon": "enter", "light": 0.6, "color": Color(0.35, 0.33, 0.4)},
	O_DUNGEON_EXIT: {"name": "stairs up", "block": false, "dungeon": "exit", "light": 0.9, "color": Color(0.8, 0.75, 0.6)},
	O_DCHEST: {"name": "old chest", "block": true, "chest": true, "dchest": "normal", "color": Color(0.7, 0.5, 0.25)},
	O_DCHEST_RICH: {"name": "treasure chest", "block": true, "chest": true, "dchest": "rich", "light": 0.5, "color": Color(0.95, 0.8, 0.3)},
	O_BOSS_CHEST: {"name": "boss chest", "block": true, "chest": true, "dchest": "boss", "light": 1.2, "color": Color(1.0, 0.6, 0.9)},
	O_LOCKED_DOOR: {"name": "locked iron door", "block": true, "locked": true, "color": Color(0.4, 0.4, 0.45)},
	O_DOOR_UNLOCKED: {"name": "open iron door", "block": false, "deco": true, "color": Color(0.4, 0.4, 0.45)},
	O_CRACKED_WALL: {"name": "cracked wall", "block": true, "flood": true, "color": Color(0.3, 0.28, 0.32),
		"harvest": {"tool": "pickaxe", "time": 2.5, "drops": [["stone", 1, 2]], "becomes": O_RUBBLE}},
	O_ROTTEN_BARRICADE: {"name": "rotten barricade", "block": true, "flood": true, "color": Color(0.4, 0.3, 0.2),
		"harvest": {"tool": "axe", "time": 2.0, "drops": [["wood", 1, 2]], "becomes": O_RUBBLE}},
	O_PIT: {"name": "deep pit", "block": true, "pit": true, "color": Color(0.02, 0.02, 0.03)},
	O_PIT_ROPED: {"name": "pit with a rope", "block": true, "pit": true, "roped": true, "color": Color(0.5, 0.4, 0.25)},
	O_ROPE_UP: {"name": "rope", "block": false, "rope_up": true, "light": 0.5, "color": Color(0.7, 0.55, 0.3)},
	O_SPIKE_PLATE: {"name": "loose flagstone", "block": false, "dtrap": {"damage": 0.9, "slow": 1.0}, "color": Color(0.38, 0.37, 0.42)},
	O_SPIKE_PLATE_UP: {"name": "spikes", "block": false, "color": Color(0.6, 0.6, 0.65)},
	O_ARROW_TRAP: {"name": "arrow slit", "block": true, "arrow_trap": true, "color": Color(0.25, 0.24, 0.28)},
	O_VENT: {"name": "gas vent", "block": false, "vent": true, "color": Color(0.35, 0.45, 0.3)},
	O_BRAZIER: {"name": "brazier", "block": true, "light": 1.4, "color": Color(1.0, 0.6, 0.2)},
	O_PILLAR: {"name": "pillar", "block": true, "color": Color(0.45, 0.44, 0.5)},
	O_COFFIN: {"name": "sarcophagus", "block": true, "coffin": true, "color": Color(0.5, 0.48, 0.52)},
	O_COFFIN_OPEN: {"name": "open sarcophagus", "block": true, "color": Color(0.4, 0.38, 0.42)},
	O_BOOKSHELF: {"name": "bookshelf", "block": true, "color": Color(0.45, 0.3, 0.18),
		"harvest": {"tool": "", "time": 1.5, "drops": [["wood", 1, 2], ["old_page", 0, 2]], "becomes": O_RUBBLE}},
	O_SHRINE: {"name": "ancient shrine", "block": true, "shrine": true, "light": 1.0, "color": Color(0.6, 0.9, 1.0)},
	O_SHRINE_USED: {"name": "dim shrine", "block": true, "color": Color(0.4, 0.45, 0.5)},
	O_PORTAL: {"name": "exit portal", "block": false, "dungeon": "exit", "light": 1.8, "color": Color(0.6, 0.4, 1.0)},
	O_URN: {"name": "old urn", "block": true, "color": Color(0.6, 0.45, 0.3),
		"harvest": {"tool": "", "time": 0.6, "drops": [["coins", 0, 6], ["lesser_heal_potion", 0, 1], ["bone", 0, 1]], "becomes": O_RUBBLE}},
	O_SKULL_PILE: {"name": "pile of skulls", "block": false, "deco": true},
	O_MEAT_BAIT: {"hp": 40.0, "name": "meat bait", "block": false, "build": "meat_bait", "lure": ["wolf", "dire_wolf", "fox", "boar", "black_bear", "werewolf", "giant_rat", "ghoul", "cave_bat"], "color": Color(0.8, 0.3, 0.3)},
}
const LURE_TIME := 45.0


const EDGE_PRIORITY := {
	G_WATER: 0, G_LAVA: 0, G_SHALLOW: 1, G_ICE: 2, G_MUD: 3, G_ASH: 3, G_CAVE_FLOOR: 3,
	G_DIRT: 4, G_ROCK_GROUND: 4, G_BOG: 3, G_CHASM: 0, G_SAND: 5, G_DESERT_SAND: 5, G_DRY_GRASS: 6,
	G_GRASS: 7, G_JUNGLE_GRASS: 7, G_SNOW: 8,
	G_TOXIC_POOL: 0, G_XENO_POOL: 0, G_GREY_SAND: 5, G_PLATING: 4, G_RUST_DIRT: 6, G_XENO_GLOW: 6, G_XENO_MOSS: 7,
}


static func ground(id: int) -> Dictionary:
	return GROUND.get(id, {})


static func obj(id: int) -> Dictionary:
	return OBJECTS.get(id, {})


static func biome(id: int) -> Dictionary:
	return BIOMES.get(id, BIOMES[B_OCEAN])


static func biome_world(id: int) -> String:
	return String(biome(id).get("world", "medieval"))


static func level_range(id: int) -> Vector2:
	## The level range of a biome (its own "levels", else its tier's).
	var b := biome(id)
	return b.levels if b.has("levels") else TIER_LEVELS.get(int(b.tier), Vector2(1, 25))


static func object_id(n: String) -> int:
	for k in OBJECTS:
		if OBJECTS[k].get("build", "") == n or OBJECTS[k].name == n:
			return k
	return 0


static func ground_id(n: String) -> int:
	for k in GROUND:
		if GROUND[k].name == n or GROUND[k].get("build", "") == n:
			return k
	return 0
