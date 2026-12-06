extends Node
## Dev helpers, driven by command-line args after "--":
##   --shot=out.png   save a screenshot after --frames=N frames, then quit
##   --night          start at 22:00
##   --give           fill the backpack with test materials
##   --craft          open the crafting window
##   --base           build a little test base next to the player
##   --enemies        spawn a few monsters nearby
##   --selftest       run the automated gameplay checks and quit
##   --arena          open Arena vs Bot (add --arena-fight to start the default fight)
##   --duelsim        bot-vs-bot PvP duels between random builds (--duels=N --seed=S --out=file)

var _shot := ""
var _frames := 90
var _n := 0
var _args: PackedStringArray


func _ready() -> void:
	_args = OS.get_cmdline_user_args()
	process_mode = Node.PROCESS_MODE_ALWAYS  # screenshots work even on paused screens
	for a in _args:
		if a == "--selftest" or a == "--duelsim" or a == "--arena" or a == "--raid" or a.begins_with("--shot") or a == "--census" or a == "--census-scifi" or a.begins_with("--preview") or a == "--skip-class":
			Game.skip_class_select = true
	if "--creative" in _args:
		Game.creative = true
	if "--show-class" in _args:
		Game.skip_class_select = false
	for a in _args:
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--frames="):
			_frames = int(a.substr(9))
		elif a == "--night":
			Game.time = Game.DAY_LENGTH * 22.0 / 24.0
	if "--census" in _args:
		add_child(load("res://scripts/tests/census.gd").new())
	if "--census-scifi" in _args:
		add_child(load("res://scripts/tests/census_scifi.gd").new())
	for a in _args:
		if a.begins_with("--nettest="):
			add_child(load("res://scripts/tests/nettest.gd").new())
		if a.begins_with("--nettest2="):
			add_child(load("res://scripts/tests/nettest2.gd").new())
	if "--duelsim" in _args:   # PvP balance lab (scripts/tests/duel_sim.gd)
		add_child(load("res://scripts/tests/duel_sim.gd").new())
		return
	if "--selftest" in _args:
		var script: GDScript = load("res://scripts/tests/selftest.gd")
		if script == null or not script.can_instantiate():
			push_error("selftest failed to load")
			get_tree().quit(2)
			return
		add_child(script.new())


func _process(_delta: float) -> void:
	_n += 1
	if _n == 3:
		_apply_setup()
	if _shot != "" and _n == _frames:
		get_viewport().get_texture().get_image().save_png(_shot)
		print("screenshot saved: ", _shot)
		get_tree().quit()


func _apply_setup() -> void:
	var p := Game.player
	if p == null:
		return
	for a in _args:
		if a.begins_with("--class="):
			p.become_class(a.substr(8))
	if "--arena" in _args or "--raid" in _args:   # straight to the Arena / Raid vs Bot setup (--arena-fight: start the default fight)
		var setup := ArenaSetup.new()
		if "--raid" in _args:
			setup.mode = "raid"
		get_tree().current_scene.add_child(setup)
		if "--arena-fight" in _args:
			setup._fight.call_deferred()
			if "--raid-peek" in _args:   # Raid vs Bot screenshots: stand right below the base
				(func(): Game.player.teleport(Game.world.cell_pos(RaidMode.current.core_cell) + Vector2(0, 150), true)).call_deferred()
			if "--arena-now" in _args:   # skip the prep
				(func(): (RaidMode.current if RaidMode.current != null else ArenaMode.current).start_now()).call_deferred()
	var w := Game.world
	if "--give" in _args:
		for it in [["wood", 60], ["stone", 40], ["gel", 10], ["wood_wall", 20], ["door", 2], ["campfire", 1], ["raw_meat", 3]]:
			p.inventory.add(it[0], it[1])
	if "--base" in _args:
		var o := p.cell() + Vector2i(1, -3)
		for x in range(0, 5):
			for y in range(0, 4):
				var c := o + Vector2i(x, y)
				w.set_object(c, 0)
				w.set_ground(c, Defs.G_WOOD_FLOOR)
				if x == 0 or x == 4 or y == 0:
					w.set_object(c, Defs.O_STONE_WALL if y == 0 else Defs.O_WOOD_WALL)
		w.set_object(o + Vector2i(2, 3), Defs.O_DOOR_OPEN)
		w.set_object(o + Vector2i(1, 1), Defs.O_WORKBENCH)
		w.set_object(o + Vector2i(3, 1), Defs.O_CAMPFIRE)
		w.set_object(o + Vector2i(3, 2), Defs.O_TORCH)
	if "--enemies" in _args:
		var kinds := ["wolf", "slime", "skeleton"]
		for i in 3:
			var c := p.cell() + Vector2i(-4 + i * 4, 4)
			w.set_object(c, 0)
			Spawner.spawn(kinds[i], w.cell_pos(c))
	if "--fight" in _args:
		# a frozen combat moment for screenshots: wolf + archer winding up, bolt in flight
		var c := p.cell()
		for y in range(c.y - 6, c.y + 7):
			for x in range(c.x - 9, c.x + 9):
				if Defs.obj(w.get_object(Vector2i(x, y))).get("block", false):
					w.set_object(Vector2i(x, y), 0)
		var wolf := Spawner.spawn("wolf", p.global_position + Vector2(40, 22))
		var arch := Spawner.spawn("skeleton", p.global_position + Vector2(-170, -40))
		var sl := Spawner.spawn("slime", p.global_position + Vector2(140, -60))
		await get_tree().physics_frame
		for e in [wolf, arch]:
			e._start_windup(p.global_position - e.global_position)
		get_tree().paused = false
		sl.state = "recover"
		sl._state_t = 30.0
		p.cast(0, sl.global_position)
		p.cast(3, p.global_position + Vector2(60, 110))
		p.target = wolf
	for a in _args:
		if a.begins_with("--goto="):
			_goto(a.substr(7))
		if a.begins_with("--poi="):
			# teleport next to the nearest structure of this type
			var want := a.substr(6)
			var best: Dictionary = {}
			for q in w.layout.pois:
				if q.type == want and (best.is_empty() or Vector2(q.cell).distance_to(Vector2(p.cell())) < Vector2(best.cell).distance_to(Vector2(p.cell()))):
					best = q
			if not best.is_empty():
				for r in 12:
					var c: Vector2i = best.cell + Vector2i(0, 4 + r)
					if w.is_walkable_static(c):
						p.teleport(w.cell_pos(c))
						break
	if "--zoo" in _args:
		# lineup of creatures for screenshots (frozen in place)
		Game.time = Game.DAY_LENGTH * 22.0 / 24.0 if "--night" in _args else Game.time
		var kinds := ["frog", "squirrel", "turkey", "deer", "fox", "boar", "porcupine", "wolf",
			"slime", "big_slime", "salamander", "monkey", "huge_ant", "goblin", "goblin_archer", "goblin_shaman",
			"goblin_brute", "bandit", "bandit_archer", "bandit_chief", "black_bear", "giant_spider", "fairy", "dire_wolf",
			"unicorn", "troll", "ent", "cyclops"]
		var c0 := p.cell()
		for y in range(c0.y - 6, c0.y + 7):
			for x in range(c0.x - 10, c0.x + 11):
				w.set_object(Vector2i(x, y), 0)
				w.set_ground(Vector2i(x, y), Defs.G_GRASS)
		for i in kinds.size():
			var pos := p.global_position + Vector2(-270 + (i % 7) * 90, -130 + (i / 7) * 82)
			var e := Spawner.spawn(kinds[i], pos, 99)
			e.set_physics_process(false)
			if kinds[i] == "ent":
				e.call_deferred("_wake")
		p.global_position += Vector2(0, 190)
	for a in _args:
		if a.begins_with("--skills="):
			# open the skill window on a tab, with some progress to show
			p.gain_xp(Player.xp_to_next(1) * 40)
			var ords: Array = p.orders.keys()
			for i in 27:
				p.add_order_point(ords[0])
			for i in 6:
				p.add_order_point(ords[1])
			p.gain_weapon_xp("sword", 3000)
			p.learn_skill("lunge")
			p.learn_skill("sword_edge")
			Game.hud.skills_panel._tab = a.substr(9)
			Game.hud.skills_panel.toggle()
	for a in _args:
		if a.begins_with("--order="):
			# show off an order's look: --order=blood:60
			var parts := a.substr(8).split(":")
			p.level = 80
			p._apply_level_stats()
			for i in int(parts[1]) if parts.size() > 1 else 30:
				p.add_order_point(parts[0])
			p.hp = p.max_hp * 0.4
	if "--craft" in _args:
		Game.hud.toggle_crafting()
	for a in _args:
		if a.begins_with("--dungeon="):   # --dungeon=0..4 or small / medium / large
			var want := a.substr(10)
			for dg in Game.world.layout.dungeons:
				if str(dg.id) == want or dg.size == want:
					Game.dungeons.enter(dg, true)
					if "--boss-room" in _args:
						var rm: Dictionary = dg.rooms[dg.boss_room]
						Game.player.teleport(Game.world.cell_pos(rm.center + Vector2i(0, rm.rect.size.y / 2 - 2)), true)
						Game.player.level = 26
						Game.player._apply_level_stats()
					if "--outside" in _args:
						Game.dungeons.leave(dg)
						Game.time = Game.DAY_LENGTH * 0.5
					break
	for a in _args:
		if a.begins_with("--creative-tab="):
			Game.creative = true
			Game.hud.creative._tab = a.substr(15)
			Game.hud.creative.toggle()


func _goto(what: String) -> void:
	## Teleport into a biome (forest, beach, jungle, desert, snow, hills, volcano) or "cave".
	var p := Game.player
	var w := Game.world
	var L := w.layout
	if what == "cave":
		var cave: Dictionary = L.caves[0]
		p.teleport(w.cave_entry_point(cave.entrance))
		return
	var want := -1
	for b in Defs.BIOMES:
		if Defs.BIOMES[b].name.to_lower() == what:
			want = b
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for y in L.ch:
		for x in L.cw:
			var i := L.idx(x, y)
			if L.biome[i] == want and L.ridge[i] == 0 and L.coastd[i] > 3.0:
				var d := Vector2(x, y).distance_to(Vector2(L.spawn_coarse))
				if d < bd:
					bd = d
					best = Vector2i(x, y)
	if best.x < 0:
		return
	# step a bit further in so we see the biome, then find a free tile
	var cell := best * WorldLayout.SCALE + Vector2i(4, 4)
	cell += Vector2i((cell - L.spawn_cell).sign()) * 20
	for r in 30:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dy)
				if w.is_walkable_static(c) and w.get_biome(c) == want:
					p.teleport(w.cell_pos(c))
					return
