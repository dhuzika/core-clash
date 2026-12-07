class_name Structures
## Every structure the world can place, as data, plus the builder that turns a
## design into actual tiles with random variety:
##   - a random variant, mirrored / rotated
##   - "ruin": walls and fences randomly broken
##   - "patch": an organic disc of trodden ground underneath
##   - "decor": a few props scattered naturally around it
## Placement rules (where it can appear, how far from others) live in the
## definition too; WorldLayout does the placing.
##
## Legend:  ' ' keep terrain   '.' clear   ',' dirt   '~' mud   ';' grass   'w' water  's' shallow
##   '=' bridge  'f' wood floor  'g' stone floor  'n' sandstone floor  'a' ash  'L' lava
##   T tent  F fence  C campfire  X chest  W wood wall  D door  S stone wall  R ruin wall
##   Y sandstone wall  B crate  K barrel  b bones  p palm  o boulder  O obsidian  c fire crystal
##   t torch  r rock  u mossy rock  V watchtower  G grave  U totem  E egg sac  e web  N wolf den
##   H bear cave  Q fairy stone  m mushrooms  A ancient oak  i oak  d dead tree  Z statue  I well
##   k crops  J scarecrow  v wagon  l log pile  h fire pit  q log seat  x fallen log  y drying rack
##   M anthill  @ queen mound  * wildflowers  j stump  P slime goo  z rubble

const OBJ := {
	"T": Defs.O_TENT, "F": Defs.O_FENCE, "C": Defs.O_CAMPFIRE, "X": Defs.O_CHEST, "W": Defs.O_WOOD_WALL,
	"D": Defs.O_DOOR, "S": Defs.O_STONE_WALL, "R": Defs.O_RUIN_WALL, "Y": Defs.O_SANDSTONE_WALL,
	"B": Defs.O_CRATE, "K": Defs.O_BARREL, "b": Defs.O_BONES, "p": Defs.O_PALM, "o": Defs.O_BOULDER,
	"O": Defs.O_OBSIDIAN_ROCK, "c": Defs.O_FIRE_CRYSTAL, "t": Defs.O_TORCH, "r": Defs.O_ROCK, "u": Defs.O_MOSSY_ROCK,
	"V": Defs.O_WATCHTOWER, "G": Defs.O_GRAVE, "U": Defs.O_TOTEM, "E": Defs.O_EGG_SAC, "e": Defs.O_WEB,
	"N": Defs.O_DEN, "H": Defs.O_BEAR_CAVE, "Q": Defs.O_FAIRY_STONE, "m": Defs.O_MUSHROOM, "A": Defs.O_OLD_OAK,
	"i": Defs.O_TREE, "d": Defs.O_DEAD_TREE, "Z": Defs.O_STATUE, "I": Defs.O_WELL, "k": Defs.O_CROPS,
	"J": Defs.O_SCARECROW, "v": Defs.O_WAGON, "l": Defs.O_LOGPILE, "h": Defs.O_ASHPIT, "q": Defs.O_LOG_SEAT,
	"x": Defs.O_FALLEN_LOG, "y": Defs.O_RACK, "M": Defs.O_ANTHILL, "@": Defs.O_QUEEN_MOUND, "*": Defs.O_FLOWERS2,
	"j": Defs.O_STUMP, "P": Defs.O_GOO, "z": Defs.O_RUBBLE,
	# sci-fi:  1 scrap pile  2 concrete  3 terminal  4 wreck  5 dome wall  6 lamp  7 debris  8 glowcap  9 spine tree
	#          0 xeno crystal  ! pod plant  # supply crate  $ hive mound  % drone hub  & escape pod
	"1": Defs.O_SCRAP_PILE, "2": Defs.O_CONCRETE, "3": Defs.O_TERMINAL, "4": Defs.O_WRECK, "5": Defs.O_DOME_WALL,
	"6": Defs.O_LAMP_POST, "7": Defs.O_DEBRIS, "8": Defs.O_GLOWCAP, "9": Defs.O_SPINE_TREE, "0": Defs.O_XENO_CRYSTAL,
	"!": Defs.O_POD_PLANT, "#": Defs.O_SUPPLY_CRATE, "$": Defs.O_HIVE_MOUND, "%": Defs.O_DRONE_HUB, "&": Defs.O_ESCAPE_POD,
	#          [ bunker wall  { sandbags  < command console  > military crate  : crashed UFO  / UFO hull
	"[": Defs.O_BUNKER_WALL, "{": Defs.O_SANDBAGS, "<": Defs.O_COMMAND_CONSOLE, ">": Defs.O_SUPPLY_CRATE_RICH,
	":": Defs.O_UFO, "/": Defs.O_UFO_HULL,
	#          § sealed armory  ¥ chitin wall  £ cargo container  ¢ pallets  µ loader mech  ¤ generator
	#          ¶ planter  ß mutant tree  ± giant carcass  ø psi bloom
	"§": Defs.O_ARMORY_SEALED, "¥": Defs.O_CHITIN_WALL, "£": Defs.O_CARGO, "¢": Defs.O_PALLETS, "µ": Defs.O_BROKEN_MECH,
	"¤": Defs.O_GENERATOR, "¶": Defs.O_PLANTER, "ß": Defs.O_MUTANT_TREE, "±": Defs.O_CARCASS, "ø": Defs.O_PSI_BLOOM,
	# constructions:  Æ locked hoard (opens when the lair's champion dies)  Þ castle tower  ¡ banner  Ç cauldron
	#   Ñ throne  Ð stake wall  Œ scrap barricade  ¿ comms dish  Ã mine shaft
	#   ore rocks:  ª copper  º iron  « coal  » silver  ¬ gold
	"Æ": Defs.O_TREASURE_SEALED, "Þ": Defs.O_CASTLE_TOWER, "¡": Defs.O_BANNER, "Ç": Defs.O_CAULDRON, "Ñ": Defs.O_THRONE,
	"Ð": Defs.O_STAKE_WALL, "Œ": Defs.O_SCRAP_WALL, "¿": Defs.O_COMMS_DISH, "Ã": Defs.O_MINE_ENTRANCE,
	"ª": Defs.O_COPPER_ROCK, "º": Defs.O_IRON_ROCK, "«": Defs.O_COAL_ROCK, "»": Defs.O_SILVER_ROCK, "¬": Defs.O_GOLD_ROCK,
}
const GROUND := {
	",": Defs.G_DIRT, "~": Defs.G_MUD, ";": Defs.G_GRASS, "w": Defs.G_WATER, "s": Defs.G_SHALLOW, "=": Defs.G_BRIDGE,
	"f": Defs.G_WOOD_FLOOR, "g": Defs.G_STONE_FLOOR, "n": Defs.G_SANDSTONE_FLOOR, "a": Defs.G_ASH, "L": Defs.G_LAVA,
	"^": Defs.G_RUST_DIRT, "+": Defs.G_PLATING, "?": Defs.G_XENO_GLOW,
}
const BREAKABLE := ["W", "S", "R", "Y", "F", "5", "[", "¥", "Ð", "Œ"]

const F := Defs.B_FOREST

# ------------------------------------------------------------------------------------------------
# lvl: zone danger range   rarity: pick weight   need: water / dense / open (optional)
# spacing: min tiles to any other structure   home: creatures that live here (respawn)
# occupants: [{chance, party, night?}] rolled once — rare visitors at random places
# core: the object that, if destroyed, stops the home from respawning   trail: joined by paths
const DEFS := {
	# ======================= creature homes (forest)
	"wolf_den": {"biomes": [F], "lvl": [4, 22], "rarity": 3.0, "spacing": 26, "need": "open",
		"variants": [["..o..", ".obo.", "o.N.o", ".b.b."], [".uo..", "o.N.o", "..b.u", ".b..."]],
		"patch": [",", 1], "decor": [["b", 1, 3, 4], ["r", 0, 2, 5]],
		"home": {"party": [["wolf", 2, 4, 0], ["dire_wolf", 0, 1, 14]], "respawn": 240.0}, "core": "N"},
	"bear_cave": {"biomes": [F], "lvl": [10, 22], "rarity": 2.0, "spacing": 26, "need": "dense",
		"variants": [["uo.ou", "o.H.o", "u...u"], ["o.u..", ".oHo.", "..b.u"]],
		"decor": [["u", 1, 2, 4], ["b", 0, 2, 3]],
		"home": {"party": [["black_bear", 1, 2, 0]], "respawn": 300.0}, "core": "H"},
	"spider_nest": {"biomes": [F], "lvl": [10, 24], "rarity": 3.0, "spacing": 26, "need": "dense",
		"variants": [["i.e.i", ".e.e.", "e.E.e", ".e.ei", "i.b.."], [".e.i.", "e.E.e", "i.e.b", "..e.."]],
		"decor": [["e", 3, 6, 5], ["b", 1, 2, 4]],
		"home": {"party": [["giant_spider", 2, 3, 0]], "respawn": 240.0}, "core": "E"},
	"ant_colony": {"biomes": [F], "lvl": [6, 16], "rarity": 3.0, "spacing": 26, "need": "open",
		"variants": [["M...M", "..@..", "M...."], [".M.M.", "M.@..", "...M."]],
		"patch": [",", 2], "decor": [["M", 1, 2, 6]],
		"home": {"party": [["huge_ant", 3, 6, 0]], "respawn": 200.0}, "core": "@"},
	"goblin_camp": {"biomes": [F], "lvl": [5, 20], "rarity": 4.0, "spacing": 36, "ruin": 0.25, "trail": true,
		"variants": [
			["..F.F.F..", ".F.T.T.F.", "F..b.b..F", "...CUX...", "F..b...BF", ".F.T.T.F.", "..F...F.."],
			["F.F.F.F", ".T...T.", "F.qCq.F", "..U.X..", "F.B.K.F", ".T...T."]],
		"patch": [",", 3], "decor": [["b", 1, 3, 6], ["K", 0, 2, 6]],
		"home": {"party": [["goblin", 2, 3, 0], ["goblin_archer", 1, 2, 0], ["goblin_shaman", 1, 1, 0], ["goblin_brute", 0, 1, 12]], "respawn": 300.0},
		"core": "U"},
	"bandit_hideout": {"biomes": [F], "lvl": [7, 22], "rarity": 3.0, "spacing": 36, "ruin": 0.2, "trail": true,
		"variants": [["F.FFF.F", ".T.V.T.", "F..C..F", ".B.X.K.", "F.T.T.F"], [".T.V..", "B..C.T", ".qXq..", "K.T..B"]],
		"patch": [",", 3], "decor": [["B", 0, 2, 6], ["K", 0, 2, 6]],
		"home": {"party": [["bandit", 2, 3, 0], ["bandit_archer", 1, 2, 0], ["bandit_chief", 1, 1, 0]], "respawn": 300.0}},
	"graveyard": {"biomes": [F], "lvl": [3, 24], "rarity": 2.5, "spacing": 36, "ruin": 0.35, "trail": true,
		"variants": [["FFF.FFF", "F.G.G.F", ".......", "F.G.G.F", "F.GdG.F", "FFFFFFF"], ["G.G.G", ".....", "G.d.G", ".....", "G.G.."]],
		"decor": [["b", 0, 2, 5], ["G", 0, 2, 5]],
		"home": {"party": [["zombie", 2, 3, 0], ["skeleton", 1, 2, 8], ["skeleton_archer", 0, 1, 8]], "respawn": 180.0, "night": true}},
	"fairy_ring": {"biomes": [F], "lvl": [8, 22], "rarity": 1.5, "spacing": 26, "need": "open",
		"variants": [[".m.m.", "m...m", "..Q..", "m...m", ".m.m."]],
		"decor": [["*", 3, 6, 5]],
		"home": {"party": [["fairy", 1, 3, 0]], "respawn": 240.0}, "core": "Q"},
	"ancient_grove": {"biomes": [F], "lvl": [17, 25], "rarity": 1.5, "spacing": 26, "need": "dense",
		"variants": [["..A..", "A...A", "..*..", "A...A", "..A.."], [".A..A", ".....", "A.*.A", ".....", "..A.."]],
		"decor": [["m", 1, 3, 5], ["*", 1, 3, 4]],
		"home": {"party": [["ent", 1, 2, 0]], "respawn": 400.0}},
	"slime_pond": {"biomes": [F], "lvl": [1, 12], "rarity": 3.0, "spacing": 26,
		"variants": [["..~~~..", ".~sss~.", "~sswss~", ".~sss~.", "..~~~.."], [".~~~.", "~sss~", "~sws~", ".~~~."]],
		"decor": [["P", 2, 4, 5]],
		"home": {"party": [["slime", 2, 3, 0], ["big_slime", 0, 1, 6]], "respawn": 180.0}},
	"boar_wallow": {"biomes": [F], "lvl": [3, 10], "rarity": 2.5, "spacing": 26,
		"variants": [[".~~~.", "~~~~~", ".~~x."], ["~~~..", "~~~~~", "..~~j"]],
		"decor": [["j", 0, 2, 4]],
		"home": {"party": [["boar", 1, 3, 0]], "respawn": 220.0}},
	# ======================= random places (forest) — sometimes someone is there
	"abandoned_cabin": {"biomes": [F], "lvl": [1, 25], "rarity": 3.0, "spacing": 26, "ruin": 0.3, "trail": true,
		"variants": [[".WWWWW.", ".WfffW.", ".WfXfW.", ".WfffW.", ".WWDWW."], ["WWWWWW", "WffffW", "WfXffW", "WffffD", "WWWWWW"]],
		"patch": [",", 1], "decor": [["K", 0, 1, 4], ["l", 0, 1, 4], ["*", 0, 2, 4]],
		"occupants": [{"chance": 0.25, "party": [["bandit", 1, 2, 0]]}, {"chance": 0.2, "night": true, "party": [["zombie", 1, 2, 0]]}]},
	"hunter_lodge": {"biomes": [F], "lvl": [1, 20], "rarity": 2.5, "spacing": 26, "ruin": 0.15, "trail": true,
		"variants": [[".WWWW..", ".WffW.y", ".WfXD.C", ".WWWW.y", "...l..."]],
		"patch": [",", 1], "decor": [["y", 0, 1, 4], ["q", 0, 2, 4]],
		"occupants": [{"chance": 0.2, "party": [["wolf", 2, 3, 0]]}]},
	"ruined_tower": {"biomes": [F], "lvl": [5, 25], "rarity": 2.0, "spacing": 36, "ruin": 0.35, "trail": true,
		"variants": [["..RRR..", ".R...R.", "R.gtg.R", "R.gXg.R", "R.ggg.R", ".R...R.", "..R.R.."]],
		"decor": [["z", 2, 4, 5], ["u", 0, 2, 5]],
		"occupants": [{"chance": 0.35, "night": true, "party": [["skeleton", 1, 2, 0], ["skeleton_archer", 1, 1, 0]]},
			{"chance": 0.2, "party": [["goblin", 1, 2, 0], ["goblin_archer", 1, 1, 0]]}]},
	"stone_circle": {"biomes": [F], "lvl": [1, 25], "rarity": 2.0, "spacing": 18, "trail": true,
		"variants": [["...o...", ".o...o.", "...t...", "o..X..o", ".......", ".o...o.", "...o..."], ["..o.o..", ".o...o.", "o..Z..o", ".o...o.", "..o.o.."]],
		"decor": [["*", 1, 3, 5]],
		"occupants": [{"chance": 0.15, "party": [["fairy", 1, 1, 0]]}]},
	"shrine": {"biomes": [F], "lvl": [1, 25], "rarity": 1.5, "spacing": 18, "trail": true,
		"variants": [["*.t.*", ".....", "..Z..", ".*.*.", "t...t"]],
		"patch": [",", 1], "decor": [["*", 2, 4, 4]],
		"occupants": [{"chance": 0.12, "party": [["fairy", 1, 2, 0]]}]},
	"well": {"biomes": [F], "lvl": [1, 25], "rarity": 2.0, "spacing": 18, "trail": true,
		"variants": [["..,..", ".,I,.", "..,.."]],
		"patch": [",", 1], "decor": [["K", 0, 1, 3]]},
	"abandoned_farm": {"biomes": [F], "lvl": [1, 18], "rarity": 2.0, "spacing": 36, "ruin": 0.3, "need": "open", "trail": true,
		"variants": [["FFFFFFFF", "Fkkk.kkF", "Fkk.kkkF", "Fk.J.kkF", "Fkkkk.kF", "FFF..FFF"], ["FFFFFF.", "Fkk.kF.", "FkJkkF.", "Fk.kkF.", "FF..FF."]],
		"decor": [["K", 0, 1, 5], ["l", 0, 1, 5]],
		"occupants": [{"chance": 0.3, "party": [["goblin", 1, 2, 0]]}, {"chance": 0.2, "party": [["turkey", 2, 4, 0]]}]},
	"broken_wagon": {"biomes": [F], "lvl": [1, 25], "rarity": 2.0, "spacing": 18, "trail": true,
		"variants": [["..B..", ".Kv..", "..B.b"], [".B.", "Kv.", ".bB"]],
		"patch": [",", 1],
		"occupants": [{"chance": 0.3, "party": [["bandit", 1, 2, 0], ["bandit_archer", 0, 1, 0]]}]},
	"lumber_camp": {"biomes": [F], "lvl": [1, 20], "rarity": 2.0, "spacing": 36, "need": "dense", "trail": true,
		"variants": [["j.j.l.j", ".......", "j.T.C.j", "..l...q", "j...j.."]],
		"patch": [",", 1], "decor": [["j", 1, 3, 5]],
		"occupants": [{"chance": 0.2, "party": [["goblin", 1, 2, 0], ["goblin_archer", 0, 1, 0]]}]},
	"old_campsite": {"biomes": [F], "lvl": [1, 25], "rarity": 2.5, "spacing": 18,
		"variants": [[".q.", "qhq", ".T."], ["q.h", ".q.", "..T"]],
		"patch": [",", 1],
		"occupants": [{"chance": 0.2, "party": [["bandit", 1, 2, 0]]}, {"chance": 0.15, "party": [["fox", 1, 2, 0]]}]},
	"fallen_giant": {"biomes": [F], "lvl": [1, 25], "rarity": 1.5, "spacing": 18, "need": "dense",
		"variants": [["jxxxx"], ["j", "x", "x", "x"]],
		"decor": [["m", 1, 3, 3]],
		"occupants": [{"chance": 0.15, "party": [["porcupine", 1, 1, 0]]}]},
	# ======================= other biomes (until they get their own pass)
	"shipwreck": {"biomes": [Defs.B_BEACH], "lvl": [1, 25], "rarity": 3.0, "spacing": 60,
		"variants": [["...B.b...", "..WW.WW..", ".W.....W.", ".W..X..W.", "..W...W..", "...WBW..."]], "ruin": 0.25},
	"smuggler_camp": {"biomes": [Defs.B_BEACH], "lvl": [1, 25], "rarity": 2.0, "spacing": 60,
		"variants": [[".........", ".T.B.B.T.", "....C....", ".B..X..B.", "........."]],
		"occupants": [{"chance": 0.3, "party": [["bandit", 1, 2, 0]]}]},
	"temple_ruins": {"biomes": [Defs.B_JUNGLE], "lvl": [25, 50], "rarity": 3.0, "spacing": 80, "ruin": 0.25,
		"variants": [["RRR.RRR", "RgggggR", "Rg.t.gR", ".g.X.g.", "Rg...gR", "RgggggR", "RRR.RRR"]]},
	"jungle_camp": {"biomes": [Defs.B_JUNGLE], "lvl": [25, 50], "rarity": 2.0, "spacing": 80,
		"variants": [[".F.F.F.", "F.T.T.F", "...C...", "F.B.X.F", ".F...F."]]},
	"oasis": {"biomes": [Defs.B_DESERT], "lvl": [25, 50], "rarity": 3.0, "spacing": 90,
		"variants": [["...p.p...", "..psssp..", ".pswwwsp.", ".swwwwws.", ".pswwwsp.", "..psssp..", "...p.p..."]]},
	"tomb": {"biomes": [Defs.B_DESERT], "lvl": [25, 50], "rarity": 2.0, "spacing": 80, "ruin": 0.2,
		"variants": [["YYYYYYY", "YnnnnnY", "YnYnYnY", "Ynnt.XY", "YnnnnnY", "YYY.YYY"]]},
	"frozen_fort": {"biomes": [Defs.B_SNOW], "lvl": [25, 50], "rarity": 2.5, "spacing": 80, "ruin": 0.3,
		"variants": [["SSS.SSS", "S.....S", "S.C.B.S", "...X...", "S.B...S", "SSS.SSS"]]},
	"snow_hunter_camp": {"biomes": [Defs.B_SNOW], "lvl": [25, 50], "rarity": 2.0, "spacing": 80,
		"variants": [[".......", ".T...T.", "...C...", ".B.X.b.", "......."]]},
	"ruined_castle": {"biomes": [Defs.B_HILLS], "lvl": [50, 75], "rarity": 2.5, "spacing": 90, "ruin": 0.3,
		"variants": [["RRRR.RRRRR", "RggggggggR", "RgRRggRRgR", "Rgg.tt.ggR", "....X.....", "Rgg....ggR", "RgRRggRRgR", "RggggggggR", "RRRRR.RRRR"]]},
	"orc_camp": {"biomes": [Defs.B_HILLS], "lvl": [50, 75], "rarity": 2.0, "spacing": 90,
		"variants": [["FF.FFF.FF", "F.T...T.F", "..b.C.b..", "F.T.X.T.F", "FF.FFF.FF"]]},
	"fire_shrine": {"biomes": [Defs.B_VOLCANO], "lvl": [70, 100], "rarity": 2.0, "spacing": 90,
		"variants": [["aRRa.aRRa", "Raaaaaaa.", "Rac.L.caR", "aaaLXLaaa", "Rac.L.caR", ".aaaaaaaR", "aRRa.aRRa"]]},
	# ======================= SCI-FI: Ruined Colony
	"crash_pod": {"biomes": [Defs.B_COLONY], "lvl": [1, 16], "rarity": 3.5, "spacing": 30,
		"variants": [["..7.7..", ".7.&.7.", "..#.7..", "7.....7"], [".7...", "7&.#.", ".7.7."]],
		"patch": ["^", 2], "decor": [["7", 2, 4, 5], ["1", 0, 2, 5]],
		"occupants": [{"chance": 0.35, "party": [["scrap_rat", 2, 3, 0]]}]},
	"colony_ruin": {"biomes": [Defs.B_COLONY], "lvl": [1, 16], "rarity": 3.0, "spacing": 36, "ruin": 0.35, "trail": true,
		"variants": [["55555.55", "5++++++5", "5+3+6++5", ".++#+++.", "5++++3+5", "555.5555"],
			["..555..", ".5+++5.", "5++3++5", "5+#+++.", ".5+++5.", "..5.5.."]],
		"decor": [["7", 2, 5, 5], ["2", 0, 2, 5]],
		"occupants": [{"chance": 0.35, "party": [["security_android", 1, 1, 9]]}, {"chance": 0.3, "night": true, "party": [["irradiated_husk", 1, 3, 0]]}]},
	"scav_camp": {"biomes": [Defs.B_COLONY], "lvl": [5, 16], "rarity": 3.0, "spacing": 40, "ruin": 0.2, "trail": true,
		"variants": [[".5.5.5.", "5.....5", "..4.6..", "5..#..5", ".5.1.5."], ["5.5.5", ".6.1.", "5.#.5", ".4...", "5.5.5"]],
		"patch": ["^", 2], "decor": [["1", 1, 3, 5], ["7", 1, 3, 5]],
		"home": {"party": [["scavenger", 1, 2, 0], ["scav_gunner", 1, 2, 0]], "respawn": 300.0}},
	"drone_nest": {"biomes": [Defs.B_COLONY], "lvl": [2, 16], "rarity": 2.5, "spacing": 34,
		"variants": [["1.7.1", ".+++.", "7+%+7", ".+++.", "1.7.1"], [".1.1.", "1+%+1", ".7.7."]],
		"decor": [["1", 1, 3, 4], ["7", 1, 3, 4]],
		"home": {"party": [["scuttle_drone", 2, 3, 0], ["bomb_bot", 0, 1, 6], ["medic_drone", 0, 1, 8]], "respawn": 240.0}, "core": "%"},
	"cargo_yard": {"biomes": [Defs.B_COLONY], "lvl": [1, 16], "rarity": 3.0, "spacing": 32,
		"variants": [["£.£.¢.", "......", "£.µ.#£", "......", "¢.£.¤."], ["¢£.£¢", ".....", "£.#.µ", ".....", "¤£.£¢"]],
		"patch": ["+", 2], "decor": [["7", 1, 3, 5], ["¢", 0, 2, 5]],
		"occupants": [{"chance": 0.45, "party": [["scavenger", 1, 2, 0], ["scav_gunner", 0, 1, 7]]}, {"chance": 0.3, "party": [["junk_crawler", 2, 3, 0]]}]},
	"greenhouse": {"biomes": [Defs.B_COLONY], "lvl": [1, 16], "rarity": 2.5, "spacing": 34, "ruin": 0.3,
		"variants": [[".55.55.", "5¶.ß.¶5", "5.ß#ß.5", "5¶.ß.¶5", ".55.55."], ["55.55", "5¶ß¶5", ".ß#ß.", "5¶ß¶5", "55.55"]],
		"patch": [";", 2], "decor": [["ß", 1, 3, 5], ["¶", 0, 2, 5]],
		"occupants": [{"chance": 0.4, "night": true, "party": [["irradiated_husk", 2, 3, 0]]}, {"chance": 0.3, "party": [["rad_hound", 1, 2, 0]]}]},
	# ======================= SCI-FI: Xeno Wilds
	"hive": {"biomes": [Defs.B_XENO], "lvl": [15, 30], "rarity": 3.0, "spacing": 40,
		"variants": [["..?.?..", ".?!?!?.", "?.?$?.?", ".?!?!?.", "..?.?.."], [".?.?.", "?!$!?", ".?.?."]],
		"decor": [["!", 1, 3, 5]],
		"home": {"party": [["hive_drone", 2, 4, 0], ["acid_spitter", 0, 1, 16], ["hive_warrior", 0, 1, 22]], "respawn": 260.0}, "core": "$"},
	"crystal_grove": {"biomes": [Defs.B_XENO], "lvl": [18, 30], "rarity": 2.5, "spacing": 36,
		"variants": [[".0...0.", "0..?..0", "..?#?..", "0..?..0", ".0...0."], ["0.0.0", ".?#?.", "0.0.0"]],
		"decor": [["0", 1, 3, 5]],
		"home": {"party": [["crystal_crawler", 1, 2, 0]], "respawn": 300.0}},
	"spore_garden": {"biomes": [Defs.B_XENO], "lvl": [15, 28], "rarity": 2.5, "spacing": 34,
		"variants": [["8.!.8", "!.?.!", ".?!?.", "!.?.!", "8.!.8"], [".8.8.", "8!?!8", ".!.!."]],
		"decor": [["8", 1, 3, 5], ["!", 1, 2, 5]],
		"home": {"party": [["spore_puffer", 2, 3, 0], ["spore_behemoth", 0, 1, 24]], "respawn": 300.0}},
	"xeno_wreck": {"biomes": [Defs.B_XENO], "lvl": [16, 30], "rarity": 2.5, "spacing": 40, "ruin": 0.3,
		"variants": [["..5.5..", ".5.&.5.", "5..#..5", ".5.4.5.", "..5.5.."]],
		"decor": [["7", 2, 4, 5], ["9", 0, 2, 5]],
		"occupants": [{"chance": 0.4, "party": [["tendril_lurker", 1, 1, 0]]}, {"chance": 0.3, "night": true, "party": [["void_skitter", 2, 3, 0]]}]},
	"boneyard": {"biomes": [Defs.B_XENO], "lvl": [15, 30], "rarity": 2.5, "spacing": 36,
		"variants": [["±..±..", "..?..±", "±.?#..", "..±..±"], [".±.±.", "±?.?±", ".?#?.", "±.±.±"]],
		"decor": [["±", 1, 2, 5], ["7", 1, 3, 5]],
		"home": {"party": [["void_skitter", 2, 3, 0], ["tendril_lurker", 0, 1, 18]], "respawn": 300.0}},
	"psi_grove": {"biomes": [Defs.B_XENO], "lvl": [18, 30], "rarity": 2.0, "spacing": 36,
		"variants": [[".ø.ø.", "ø?ø?ø", ".?#?.", "ø?ø?ø", ".ø.ø."], ["ø.ø.ø", ".?#?.", "ø.ø.ø"]],
		"decor": [["ø", 1, 3, 5]],
		"home": {"party": [["psi_floater", 1, 2, 0], ["lumen_moth", 1, 2, 0]], "respawn": 300.0}},
	# ======================= SCI-FI "dungeons": military bases (colony) and crashed UFOs (xeno)
	"military_base": {"biomes": [Defs.B_COLONY], "lvl": [6, 16], "rarity": 2.0, "spacing": 90, "ruin": 0.04, "trail": true,
		# a fortified outpost: walls, gates, sandbag nests, a keep with the command console and two
		# SEALED ARMORIES that open when you hack the console (guaranteed gear a tier above the zone)
		"variants": [
			["[[[[[[[[[[[...[[[[[[[[[[[",
			 "[+++++++++++++++++++++++[",
			 "[+{{++6+++{+++{+++6++{{+[",
			 "[+++++++++++++++++++++++[",
			 "[+++++[[[[[[.[[[[[[+++++[",
			 "[+>+++[+++++++++++[+++µ+[",
			 "[+++++[+§+++++++§+[+++++[",
			 "[++{++[+++++++++++[++{++[",
			 ".+++++[+++++<+++++[+++++.",
			 "[++{++[+++++++++++[++{++[",
			 "[+++++[++>+++++>++[+++++[",
			 "[+££++[+++++6+++++[+++>+[",
			 "[+++++[[[[[[[[[[[[[+++++[",
			 "[+++++++++++++++++++++++[",
			 "[+{{¢+6+++{+++{+++6+¤{{+[",
			 "[+++++++++++++++++++++++[",
			 "[[[[[[[[[[[...[[[[[[[[[[["],
			["[[[[[[[[[...[[[[[[[[[",
			 "[+++++++++++++++++++[",
			 "[++{+++++{+{+++++{++[",
			 "[+{6{+++++++++++{6{+[",
			 "[++{++++++£++++¢+{++[",
			 "[+++++++++++++++++++[",
			 "[+++++[[[[[[[[[+++++[",
			 "[+++++[+++++++[+++++[",
			 "[+++++[+§+++§+[+++++[",
			 "[+{+++[+++++++[+++{+[",
			 ".+++>+[+++<+++[+µ+++.",
			 "[+{+++[+++++++[+++{+[",
			 "[+++++[+>+++>+[+++++[",
			 "[+++++[+++++++[+++++[",
			 "[+++++[[[[.[[[[+++++[",
			 "[+++++++++++++++++++[",
			 "[++{+¢++++¤++++++{++[",
			 "[+{6{+++++++++++{6{+[",
			 "[++{+++++{+{+++++{++[",
			 "[+++++++++++++++++++[",
			 "[[[[[[[[[[.[[[[[[[[[["]],
		"patch": ["^", 2], "decor": [["{", 3, 6, 4], ["7", 2, 4, 5], ["£", 0, 2, 5]],
		"home": {"party": [["colony_marine", 3, 5, 0], ["sentry_turret", 2, 4, 0], ["marine_heavy", 1, 2, 9], ["marine_medic", 1, 1, 9],
			["security_android", 0, 2, 9], ["base_commander", 1, 1, 12]], "respawn": 420.0, "spread": 9}, "core": "<"},
	"research_station": {"biomes": [Defs.B_XENO], "lvl": [17, 30], "rarity": 1.6, "spacing": 100, "ruin": 0.05, "trail": true,
		# an overrun lab: aliens hold it; hack its console to unseal the prototype armories
		"variants": [
			["[5555.55555555555555[",
			 "5++++++++++5++++++++5",
			 "5++++++++++5++++++++5",
			 "5++3++++¤++5++6+++§+5",
			 "5++++++++++5++++++++5",
			 "5++++++++++5++++++++5",
			 ".+6+++>++3+.+++<++++.",
			 "5++++++++++5++++++++5",
			 "5++++++++++5++++++++5",
			 "5++3++++¤++5++6+++§+5",
			 "5++++++++++5++++++++5",
			 "5++++++++++5++++++++5",
			 "[5555.55555555555555["]],
		"patch": ["+", 2], "decor": [["0", 1, 3, 5], ["7", 2, 4, 5], ["5", 0, 2, 5]],
		"home": {"party": [["alien_soldier", 3, 4, 0], ["alien_brute", 1, 2, 18], ["xeno_stalker", 1, 2, 20], ["psi_floater", 0, 1, 20],
			["tendril_lurker", 0, 1, 18]], "respawn": 420.0, "spread": 8}, "core": "<"},
	"hive_citadel": {"biomes": [Defs.B_XENO], "lvl": [21, 30], "rarity": 1.2, "spacing": 110,
		# a walled hive: kill the hive heart in the middle to crack open the royal caches beside it
		"variants": [
			["       ¥¥???¥¥       ",
			 "     ¥¥???????¥¥     ",
			 "    ¥???????????¥    ",
			 "   ¥??!???????!??¥   ",
			 "  ¥?±???????????±?¥  ",
			 " ¥??????¥¥?¥¥??????¥ ",
			 " ¥?!???¥?????¥???!?¥ ",
			 "¥?????¥???????¥?????¥",
			 "¥????¥?????????¥????¥",
			 "¥????¥?????????¥????¥",
			 "???±?¥??§?$?§??¥?±???",
			 "¥????¥?????????¥????¥",
			 "¥????¥????!????¥????¥",
			 "¥?????¥???????¥?????¥",
			 " ¥?!???¥?????¥???!?¥ ",
			 " ¥??????¥¥¥¥¥??????¥ ",
			 "  ¥?±???????????±?¥  ",
			 "   ¥???!?????!???¥   ",
			 "    ¥???????????¥    ",
			 "     ¥¥???????¥¥     ",
			 "       ¥¥¥?¥¥¥       "]],
		"decor": [["!", 2, 4, 6], ["±", 0, 2, 6]],
		"home": {"party": [["hive_drone", 4, 6, 0], ["hive_warrior", 2, 3, 0], ["acid_spitter", 2, 3, 0], ["hive_queen", 1, 1, 24]],
			"respawn": 480.0, "spread": 8}, "core": "$"},
	"crashed_ufo": {"biomes": [Defs.B_XENO], "lvl": [17, 30], "rarity": 1.6, "spacing": 110,
		"variants": [["...///...", ".///:///.", "...///..."], ["..//..", ".//://", "..///."]],
		"patch": ["?", 2], "decor": [["7", 2, 5, 5], ["/", 1, 3, 5], ["0", 0, 2, 6]]},
	# ======================= CHAMPION LAIRS (overworld mini-bosses; the hoard opens when the champion dies)
	"castle_ruins": {"biomes": [F], "lvl": [13, 25], "rarity": 1.0, "spacing": 110, "ruin": 0.08, "trail": true,
		"variants": [[
			"ÞSSSSSSSSSS.SSSSSSSSSSÞ",
			"SgggggggggggggggggggggS",
			"Sg¡ggggggggggggggggg¡gS",
			"SgggggÞSSSSSSSSSÞgggggS",
			"SgggggSgggggggggSgggggS",
			"SgKgggSgÆgggggÆgSgggBgS",
			"SgggggSggggÑggggSgggggS",
			"SgggggSgtgggggtgSgggggS",
			"SgggggÞSSSS.SSSSÞgggggS",
			"SgggggggggggggggggggggS",
			"Sg¡ggggggXgggggBgggg¡gS",
			"SgggggggggggggggggggggS",
			"ÞSSSSSSSSSSSSSSSSSSSSSÞ"]],
		"patch": [",", 2], "decor": [["z", 2, 4, 5], ["d", 1, 3, 6]],
		"home": {"party": [["black_knight", 1, 1, 0], ["castle_guard", 3, 4, 0], ["castle_archer", 2, 2, 0]], "respawn": 900.0, "spread": 6}},
	"bandit_fort": {"biomes": [F], "lvl": [10, 24], "rarity": 1.2, "spacing": 100, "ruin": 0.1, "trail": true,
		"variants": [[
			"ÐÐÐÐÐÐ..ÐÐÐÐÐÐ",
			"ÐV,,,,,,,,,,VÐ",
			"Ð,T,,,C,,,T,,Ð",
			"Ð,,,,,,,,,,,,Ð",
			"Ð,B,,,Æ,,,K,,Ð",
			"Ð,T,,,,,,,T,BÐ",
			"ÐV,,K,,X,,,,VÐ",
			"ÐÐÐÐÐÐÐÐÐÐÐÐÐÐ"]],
		"patch": [",", 2], "decor": [["B", 1, 2, 5], ["K", 1, 2, 5], ["x", 0, 2, 6]],
		"home": {"party": [["bandit_warlord", 1, 1, 0], ["bandit", 3, 4, 0], ["bandit_archer", 2, 2, 0]], "respawn": 900.0, "spread": 5}},
	"goblin_stronghold": {"biomes": [F], "lvl": [7, 22], "rarity": 1.2, "spacing": 100, "ruin": 0.12, "trail": true,
		"variants": [[
			"ÐÐÐÐÐ...ÐÐÐÐÐ",
			"Ð,T,,b,b,,T,Ð",
			"Ð,,,U,,,U,,,Ð",
			"Ð,b,,,Ñ,,,b,Ð",
			"Ð,,,,,Æ,,,,,Ð",
			"Ð,T,,C,,,,T,Ð",
			"ÐÐÐÐÐÐÐÐÐÐÐÐÐ"]],
		"patch": [",", 3], "decor": [["b", 2, 4, 5], ["U", 0, 1, 5]],
		"home": {"party": [["goblin_king", 1, 1, 0], ["goblin", 3, 4, 0], ["goblin_archer", 1, 2, 0], ["goblin_shaman", 1, 1, 0]], "respawn": 900.0, "spread": 5}},
	"witch_hut": {"biomes": [F], "lvl": [12, 25], "rarity": 1.0, "spacing": 90,
		"variants": [[
			"~~d~~~~~d~~",
			"~~~WWWWW~~~",
			"~d~WfÇfW~d~",
			"~~~WfÆfW~~~",
			"~~~WW.WW~~~",
			"~~~~~~~~~~~",
			"~G~~Ç~~~G~~",
			"~~~~~~~~~~~"]],
		"patch": ["~", 2], "decor": [["d", 2, 4, 5], ["m", 1, 3, 5], ["P", 1, 2, 5]],
		"home": {"party": [["bog_witch", 1, 1, 0], ["slime", 2, 3, 0]], "respawn": 900.0, "spread": 4}},
	"gorehorn_wallow": {"biomes": [F], "lvl": [6, 22], "rarity": 1.0, "spacing": 80,
		"variants": [[
			"..~~~~~..",
			".~~~~~~~.",
			"~~b~~~x~~",
			"~~~~Æ~~~~",
			"~x~~~~b~~",
			".~~~~~~~.",
			"..~~~~~.."]],
		"patch": ["~", 2], "decor": [["o", 1, 3, 5], ["x", 1, 2, 6], ["b", 1, 2, 5]],
		"home": {"party": [["gorehorn", 1, 1, 0], ["boar", 2, 3, 0]], "respawn": 900.0, "spread": 4}},
	"greymane_den": {"biomes": [F], "lvl": [10, 24], "rarity": 1.0, "spacing": 80,
		"variants": [[
			"..oo.oo..",
			".o,,,,,o.",
			"o,,b,N,,o",
			".,,,,,,,.",
			"o,b,Æ,,bo",
			".o,,,,,o.",
			"..o.o.oo."]],
		"patch": [",", 2], "decor": [["b", 1, 3, 5], ["r", 1, 2, 5]],
		"home": {"party": [["greymane", 1, 1, 0], ["wolf", 2, 3, 0], ["dire_wolf", 0, 1, 16]], "respawn": 900.0, "spread": 4}},
	# ======================= other constructions (forest)
	"watch_fort": {"biomes": [F], "lvl": [6, 22], "rarity": 2.0, "spacing": 60, "ruin": 0.12, "trail": true,
		"variants": [
			["ÞSS.SSÞ", "SgggggS", "Sg¡gXgS", "SgggggS", "ÞSSSSSÞ"],
			["ÞSSSSSSÞ", "SggggggS", "SgXgg¡gS", ".gggggBS", "ÞSSSSSSÞ"]],
		"patch": [",", 2], "decor": [["z", 0, 2, 4]],
		"home": {"party": [["castle_guard", 2, 3, 0], ["castle_archer", 1, 2, 0]], "respawn": 420.0, "spread": 4}},
	"old_mine": {"biomes": [F], "lvl": [8, 25], "rarity": 1.6, "spacing": 70, "ruin": 0.1, "trail": true,
		"variants": [[
			",,ªr,,º,,r,",
			",o,,,,,,,o,",
			"r,,,,Ã,,,,ª",
			",,«,,,,,»,,",
			"º,,B,,v,K,,",
			",o,,,X,,,o,",
			",,r,,¬,,ª,,"]],
		"patch": [",", 3], "decor": [["r", 2, 4, 5], ["z", 1, 2, 5], ["ª", 0, 2, 5]],
		"home": {"party": [["bandit", 1, 2, 0], ["kobold", 1, 2, 14], ["kobold_sapper", 0, 1, 16]], "respawn": 420.0, "spread": 4}},
	# ======================= sci-fi champion lairs + constructions
	"raider_fortress": {"biomes": [Defs.B_COLONY], "lvl": [6, 16], "rarity": 1.2, "spacing": 90, "ruin": 0.08, "trail": true,
		"variants": [[
			"ŒŒŒŒŒ..ŒŒŒŒŒ",
			"Œ^{^^^^^^{^Œ",
			"Œ^^4^^^^1^^Œ",
			"Œ^^^^§§^^^^Œ",
			"Œ6^#^^^^#^6Œ",
			"Œ^^1^^^^4^^Œ",
			"ŒŒŒŒŒŒŒŒŒŒŒŒ"]],
		"patch": ["^", 2], "decor": [["1", 1, 3, 5], ["7", 1, 3, 5]],
		"home": {"party": [["raider_king", 1, 1, 0], ["scavenger", 3, 4, 0], ["scav_gunner", 2, 2, 0]], "respawn": 900.0, "spread": 5}},
	"mech_graveyard": {"biomes": [Defs.B_COLONY], "lvl": [8, 16], "rarity": 1.0, "spacing": 90,
		"variants": [[
			"..µ....1..µ.",
			".1..4.....7.",
			"7...¤....4..",
			"..µ..§§..1..",
			".4.....µ...7",
			"..7..1....µ."]],
		"patch": ["^", 3], "decor": [["7", 2, 4, 5], ["1", 1, 2, 5]],
		"home": {"party": [["scrap_titan", 1, 1, 0], ["junk_crawler", 2, 3, 0], ["scrap_rat", 1, 2, 0]], "respawn": 900.0, "spread": 5}},
	"comms_relay": {"biomes": [Defs.B_COLONY], "lvl": [3, 16], "rarity": 2.0, "spacing": 50, "ruin": 0.1, "trail": true,
		"variants": [["+++++++", "+3+¿+3+", "+#+++#+", "+¤+6+#+", "+++++++"], ["++++++", "+¿++3+", "+#+¤++", "+3++#+", "++++++"]],
		"patch": ["^", 2], "decor": [["7", 1, 2, 4], ["{", 0, 2, 4]],
		"home": {"party": [["scuttle_drone", 2, 3, 0], ["sentry_turret", 1, 1, 6], ["security_android", 0, 1, 10]], "respawn": 420.0, "spread": 3}},
	"stalker_den": {"biomes": [Defs.B_XENO], "lvl": [17, 30], "rarity": 1.0, "spacing": 90,
		"variants": [[
			"..0..9..0..",
			".?????????.",
			"0??b???b??0",
			"9??±?§?±??9",
			"0??b???b??0",
			".?????????.",
			"..0..9..0.."]],
		"patch": ["?", 2], "decor": [["0", 1, 3, 5], ["b", 1, 3, 5]],
		"home": {"party": [["stalker_prime", 1, 1, 0], ["xeno_stalker", 1, 2, 0], ["void_skitter", 1, 2, 0]], "respawn": 900.0, "spread": 4}},
	"fungal_heart": {"biomes": [Defs.B_XENO], "lvl": [18, 30], "rarity": 1.0, "spacing": 90,
		"variants": [[
			"..8..!..8..",
			".8???????8.",
			"!??ø???ø??!",
			"8???§§????8",
			"!??ø???ø??!",
			".8???????8.",
			"..8..!..8.."]],
		"patch": ["?", 2], "decor": [["8", 2, 4, 5], ["!", 1, 2, 5], ["ø", 0, 2, 5]],
		"home": {"party": [["spore_matriarch", 1, 1, 0], ["spore_puffer", 2, 3, 0]], "respawn": 900.0, "spread": 4}},
	"troll_bridge": {"biomes": [], "lvl": [0, 999], "rarity": 0.0, "spacing": 80, "variants": [["."]],
		"home": {"party": [["troll", 1, 1, 0]], "respawn": 420.0}},
	"dragon_lair": {"biomes": [], "lvl": [0, 999], "rarity": 0.0, "spacing": 0,
		"variants": [["..O..O..O..", ".O.aaaaa.O.", "..aabbbaa..", "O.ab.c.ba.O", "..ab.X.ba..", "O.ab.c.ba.O", "..aabbbaa..", ".O.aaaaa.O.", "..O..O..O.."]]},
}


static func build(type: String, rng: RandomNumberGenerator) -> Dictionary:
	## Turns a design into {cells: {offset: [ground or -1, object or -1]}, core: offset or null}.
	## object -1 = keep, 0 = clear, -2 = clear only if it blocks (margin around the footprint).
	var d: Dictionary = DEFS[type]
	var rows: Array = d.variants[rng.randi() % d.variants.size()]
	var grid := []
	for r in rows:
		grid.append(Array(String(r).split("")))
	# random transform: mirror and / or rotate
	if rng.randf() < 0.5:
		for row in grid:
			row.reverse()
	if rng.randf() < 0.5:
		grid.reverse()
	if rng.randf() < 0.5:
		var t := []
		for x in grid[0].size():
			var col := []
			for y in grid.size():
				col.append(grid[y][x])
			t.append(col)
		grid = t
	var h := grid.size()
	var w: int = grid[0].size()
	var cells := {}
	var core: Variant = null
	var ruin := float(d.get("ruin", 0.0))
	var top_left := Vector2i(-w / 2, -h / 2)
	# patch of trodden ground
	if d.has("patch"):
		var pr := int(d.patch[1])
		var pg: int = GROUND[d.patch[0]]
		for y in range(-pr - h / 2, pr + h / 2 + 1):
			for x in range(-pr - w / 2, pr + w / 2 + 1):
				var dist := Vector2(x, y).length() / (pr + maxi(w, h) * 0.45)
				if dist < 0.55 + rng.randf() * 0.3:
					cells[Vector2i(x, y)] = [pg, -2]
	# clean margin
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			var o := top_left + Vector2i(x, y)
			if not cells.has(o):
				cells[o] = [-1, -2]
	for y in h:
		for x in w:
			var ch: String = grid[y][x]
			if ch == " ":
				continue
			var o := top_left + Vector2i(x, y)
			var g: int = cells.get(o, [-1, -2])[0]
			var obj := 0
			if GROUND.has(ch):
				g = GROUND[ch]
			elif OBJ.has(ch):
				obj = OBJ[ch]
				if ch in BREAKABLE and rng.randf() < ruin:
					obj = Defs.O_RUBBLE if rng.randf() < 0.4 else 0
				if d.get("core", "") == ch and core == null:
					core = o
			cells[o] = [g, obj]
	# props scattered around
	for dec in d.get("decor", []):
		for i in rng.randi_range(int(dec[1]), int(dec[2])):
			for attempt in 8:
				var a := rng.randf() * TAU
				var r := rng.randf_range(maxf(w, h) * 0.5 + 0.5, float(dec[3]) + maxf(w, h) * 0.5)
				var o := Vector2i(roundi(cos(a) * r), roundi(sin(a) * r))
				if not cells.has(o) or cells[o][1] in [-1, -2]:
					cells[o] = [cells.get(o, [-1, -1])[0], OBJ[dec[0]]]
					break
	return {"cells": cells, "core": core, "size": Vector2i(w, h)}
