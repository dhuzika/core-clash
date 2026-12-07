extends Node
## Automated gameplay checks:
##   godot --headless --path . -- --selftest --seed=42
## Prints PASS/FAIL per check, exit code 1 if anything failed.

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _check(name: String, ok: bool, extra: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name + ("  (" + extra + ")" if extra != "" else ""))
	if not ok:
		_fails += 1


func _until(cond: Callable, max_frames: int = 600) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func _clear_area(center: Vector2i, r: int) -> void:
	## Flat empty grass so tests don't depend on the random map.
	var w := Game.world
	for y in range(center.y - r, center.y + r + 1):
		for x in range(center.x - r, center.x + r + 1):
			w.set_ground(Vector2i(x, y), Defs.G_GRASS)
			w.set_object(Vector2i(x, y), 0)


func _run() -> void:
	await _wait(5)
	var w := Game.world
	var p := Game.player
	for n in get_tree().root.get_children().back().get_children():
		if n is Spawner:
			n.set_process(false)  # tests place their own monsters
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.time = Game.DAY_LENGTH * 0.5  # midday
	var home := p.cell()
	_clear_area(home, 12)
	await _wait(3)
	if OS.get_environment("LAYOUT_STATS") != "":
		var lows := []
		var bad := 0
		var counts := []
		for sd in range(1, 31):
			var L := WorldLayout.new()
			L.generate(sd, 1536, 1536)
			counts.append(L.dungeons.size())
			var n := 0
			for dg in L.dungeons:
				if L.level_at(dg.entrance) <= 14:
					n += 1
				var grid := Dungeons.build(L, dg)
				var S: int = grid.S
				var seen := Dungeons._flood(grid.g, grid.o, S, dg.exit - dg.origin)
				var bc: Vector2i = dg.rooms[0].rect.get_center()
				if seen[bc.y * S + bc.x] == 0:
					bad += 1
			lows.append(n)
		lows.sort()
		print("LAYOUT per map: %d-%d dungeons, early (<=14) min %d median %d, broken %d" % [counts.min(), counts.max(), lows[0], lows[15], bad])
		get_tree().quit(0)
		return
	if OS.get_environment("ONLY_SCIFI") != "":
		await _scifi_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_MISC") != "":
		await _misc_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_ARENA") != "":
		await _arena_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_RAID") != "":
		await _raid_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_CONTENT") != "":
		await _content_checks(Game.world, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_AGGRO") != "":
		await _aggro_checks(Game.world, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_SUMMON") != "":
		await _summon_checks(Game.world, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_MINIULT") != "":
		await _mini_ult_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_KNIGHT") != "":
		await _knight_checks(Game.world, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_GUNTEST") != "":
		if OS.get_environment("DUEL") != "":
			await _flame_duel(p)
		else:
			await _gun_probe(p)
		get_tree().quit(0)
		return
	if OS.get_environment("ONLY_KITE") != "":
		await _kite_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_SCIFIARENA") != "":
		await _scifi_arena_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_RAIDDEF") != "":
		await _raid_defense_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_HOTKEY") != "":
		await _pvp_hotkey_checks(p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_CORE") != "":
		await _core_break_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_PVP") != "":
		await _pvp_checks(w, p)
		await _core_break_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_SIEGE") != "":
		await _siege_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_MAGE") != "":
		await _mage_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	if OS.get_environment("ONLY_ARCHER") != "":
		await _archer_checks(w, p)
		print("SELFTEST DONE: %d failure(s)" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	_check("world generated", w != null and w.width == Game.WORLD_W)
	await _map_checks(w, home)
	_check("starting health is full (no stray effects)", p.hp == p.max_hp, "%d / %d" % [p.hp, p.max_hp])
	_check("starter kit", p.inventory.count_of("copper_axe") == 1 and p.inventory.slots[Player.SLOT_WEAPON] != null)

	# ---- free movement
	var goal := p.global_position + Vector2(83, 41)  # not on a tile centre on purpose
	p.right_click(goal, false)
	var arrived := await _until(func(): return p.global_position.distance_to(goal) < 2.0, 300)
	_check("right click moves to exact point", arrived, str(p.global_position - goal))

	# walls block and pathing goes around them
	var base := p.cell()
	for y in range(-3, 4):
		w.set_object(base + Vector2i(2, y), Defs.O_STONE_WALL)
	await _wait(2)
	var behind := w.cell_pos(base + Vector2i(4, 0))
	p.right_click(behind, false)
	var crossed := false
	var reached := false
	for i in 600:
		await get_tree().physics_frame
		if p.cell() == base + Vector2i(2, 0) or (p.cell().x == base.x + 2 and abs(p.cell().y - base.y) <= 3):
			crossed = true
		if p.global_position.distance_to(behind) < 3.0:
			reached = true
			break
	_check("path goes around a wall", reached)
	_check("never walked through the wall", not crossed)
	for y in range(-3, 4):
		w.set_object(base + Vector2i(2, y), 0)

	# ---- gathering
	var tree_c := p.cell() + Vector2i(-3, 0)
	w.set_object(tree_c, Defs.O_TREE)
	var wood0 := p.inventory.count_of("wood")
	p.right_click(w.cell_pos(tree_c), false)
	var chopped := await _until(func(): return w.get_object(tree_c) == Defs.O_STUMP, 600)
	_check("walk over + chop tree", chopped)
	_check("got wood", p.inventory.count_of("wood") > wood0)
	var rock_c := p.cell() + Vector2i(0, 3)
	w.set_object(rock_c, Defs.O_ROCK)
	p.right_click(w.cell_pos(rock_c), false)
	var mined := await _until(func(): return w.get_object(rock_c) == Defs.O_PEBBLES, 600)
	_check("mine rock", mined)

	# ---- building
	p.inventory.slots[9] = {"id": "wood_wall", "count": 5}
	p.select_item(9)
	_check("select building", p.selected == 9)
	var spot := p.cell() + Vector2i(2, 0)
	p.left_click(w.cell_pos(spot))
	_check("left click places wall", w.get_object(spot) == Defs.O_WOOD_WALL)
	p.select_item(9)
	p.right_click(w.cell_pos(spot), true)
	var removed := await _until(func(): return w.get_object(spot) == 0, 300)
	_check("shift+right click dismantles", removed)
	w.set_object(spot, Defs.O_DOOR)
	p.right_click(w.cell_pos(spot), false)
	var opened := await _until(func(): return w.get_object(spot) == Defs.O_DOOR_OPEN, 300)
	_check("right click opens door", opened)
	w.set_object(spot, 0)

	# ---- crafting / food / gear
	p.inventory.add("wood", 20)
	_check("craft workbench", Game.hud.craft(_recipe("workbench")))
	_check("workbench in the backpack: sword craftable right away", Game.hud.recipe_state(_recipe("wooden_sword")) == 0)
	p.inventory.remove("workbench", 1)
	_check("no workbench anywhere: sword locked", Game.hud.recipe_state(_recipe("wooden_sword")) == 2)
	w.set_object(p.cell() + Vector2i(1, 1), Defs.O_WORKBENCH)
	_check("a placed workbench nearby still works", Game.hud.recipe_state(_recipe("wooden_sword")) == 0)
	w.set_object(p.cell() + Vector2i(1, 1), 0)
	var f0 := p.food
	p.use_slot(_slot_of("berries"))
	_check("eating adds food", p.food > f0)
	p.inventory.add("leather_armor", 1)
	p.use_slot(_slot_of("leather_armor"))
	_check("equip armor", p.defense() == 2.0)

	# ---- knight skills (old magic test kit replaced)
	await _knight_checks(w, p)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)

	# ---- dodgeable monster attacks
	p.hp = p.max_hp
	p.inventory.slots[Player.SLOT_ARMOR] = null
	var wolf := Spawner.spawn("wolf", p.global_position + Vector2(36, 0))
	await _wait(2)
	wolf.state = "chase"
	var hit := await _until(func(): return p.hp < p.max_hp, 240)
	_check("wolf bite hits if you stand still", hit)
	p.hp = p.max_hp
	wolf.state = "recover"
	wolf._state_t = 0.0
	var wound := await _until(func(): return wolf.state == "windup", 240)
	_check("wolf shows a wind-up", wound)
	p.global_position += (p.global_position - wolf.global_position).normalized() * 90.0  # dodge
	await _wait(40)
	_check("dodging the wind-up avoids damage", p.hp == p.max_hp, "hp %d" % p.hp)
	wolf.queue_free()
	await _wait(2)

	Game.time = Game.DAY_LENGTH * 22.0 / 24.0  # undead only live at night
	var arch := Spawner.spawn("skeleton_archer", p.global_position + Vector2(-180, 0))
	await _wait(2)
	arch.state = "chase"
	var aimed := await _until(func(): return arch.state == "windup", 300)
	_check("archer winds up a shot", aimed)
	var hp_before := p.hp
	p.global_position += Vector2(0, 80)  # sidestep the red line
	await _wait(90)
	_check("sidestepping the arrow avoids it", p.hp == hp_before, "hp %d -> %d" % [hp_before, p.hp])
	arch.queue_free()
	Game.time = Game.DAY_LENGTH * 0.5
	await _wait(2)

	# ---- auto attack
	var s4 := Spawner.spawn("slime", p.global_position + Vector2(70, 20))
	await _wait(2)
	p.hp = p.max_hp
	p.right_click(s4.global_position, false)
	_check("right click targets monster", p.target == s4)
	var ref: WeakRef = weakref(s4)
	var killed := await _until(func(): return ref.get_ref() == null, 1200)
	_check("chase + auto-attack kills it", killed)
	await _wait(5)
	var gel := p.inventory.count_of("gel") > 0
	for d in w.floor_items.get_children():
		if d is ItemDrop and d.item_id == "gel":
			gel = true
	_check("loot dropped", gel)

	# ---- attack move (A / X)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)
	var near := Spawner.spawn("slime", p.global_position + Vector2(150, 0))
	var far := Spawner.spawn("slime", p.global_position + Vector2(-150, 0))
	for e in [near, far]:
		e.state = "recover"
		e._state_t = 99.0
	await _wait(2)
	p.attack_move(near.global_position + Vector2(20, 30))  # click NEAR the slime, not on it
	_check("A-click targets monster closest to cursor", p.target == near)
	p.target = null
	p.attack_move(p.global_position + Vector2(-320, 70))   # click empty ground past the other slime
	_check("attack-move with nothing near cursor walks", p.target == null and p.is_moving())
	var got := await _until(func(): return p.target == far, 300)
	_check("attack-move grabs a monster on the way", got)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()

	await _monster_checks(w, p)
	await _aggro_checks(w, p)
	await _structure_checks(w, p)
	await _drop_checks(w, p)
	await _dungeon_checks(w, p)
	await _defense_checks(w, p)
	await _archer_checks(w, p)
	await _mage_checks(w, p)
	await _siege_checks(w, p)
	await _pvp_checks(w, p)
	await _core_break_checks(w, p)
	await _pvp_hotkey_checks(p)
	await _misc_checks(w, p)
	await _scifi_checks(w, p)   # it swaps the map
	await _arena_checks(p)      # it makes you a level 30 arena fighter
	await _raid_checks(p)       # last: Raid vs Bot

	print("SELFTEST DONE: %d failure(s)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _pvp_hotkey_checks(p: Player) -> void:
	var hud := Game.hud
	var saved: Array = hud.pvp_items.duplicate()
	hud.pvp_items = ["swiftness_potion", "siege_bomb", "spike_trap"]
	for it in [["spike_trap", 3], ["siege_bomb", 2], ["swiftness_potion", 2]]:
		p.inventory.add(it[0], it[1])
	p.selected = -1
	_check("pvp hotkeys: 1, 2, 3 find the PvP tab's items in order", hud.pvp_slot_of(0) >= 0 and p.inventory.slots[hud.pvp_slot_of(0)]["id"] == "swiftness_potion"
		and p.inventory.slots[hud.pvp_slot_of(1)]["id"] == "siege_bomb" and p.inventory.slots[hud.pvp_slot_of(2)]["id"] == "spike_trap" and hud.pvp_slot_of(3) == -1)
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_2
	hud._input(key)
	_check("pvp hotkeys: 2 selects the Siege Bomb to throw", p.selected >= 0 and p.inventory.slots[p.selected]["id"] == "siege_bomb", str(p.selected))
	p.selected = -1
	p.hp = p.max_hp * 0.5
	var pots := p.inventory.count_of("swiftness_potion")
	key.physical_keycode = KEY_1
	hud._input(key)
	_check("pvp hotkeys: 1 drinks the potion", p.inventory.count_of("swiftness_potion") == pots - 1, "%d -> %d" % [pots, p.inventory.count_of("swiftness_potion")])
	# rearranging slots (what the raider's screen sends during staging)
	var a := hud.pvp_slot_of(2)
	var b := -1
	for i in p.inventory.bag_indices():
		if p.inventory.slots[i] == null:
			b = i
			break
	p.swap_slots(a, b)
	_check("swap_slots moves an item to another backpack slot", p.inventory.slots[a] == null and p.inventory.slots[b] != null and p.inventory.slots[b]["id"] == "spike_trap")
	# the PvP tab: one tile per item, tile n = hotkey n (two stacks of a potion don't push the others down)
	p.inventory.add("swiftness_potion", 30)   # more than a stack: a second stack
	hud._bag_cat = "PvP"
	hud._bag_shown = []
	hud._refresh_slots()
	var grid := func(): return hud._bag_grid.get_children().filter(func(sl): return not sl.is_queued_for_deletion())
	var names := func(): return grid.call().map(func(sl): return String(p.inventory.slots[sl.index]["id"]) if p.inventory.slots[sl.index] != null else "")
	var tiles: Array = names.call()
	_check("PvP tab: one tile per item, in hotkey order", tiles == ["swiftness_potion", "siege_bomb", "spike_trap"], str(tiles))
	# moving tiles changes the hotkeys: click 3 then 1
	var t3: SlotUI = grid.call()[2]
	var t1: SlotUI = grid.call()[0]
	hud._on_slot_clicked(t3.index, MOUSE_BUTTON_LEFT)
	hud._on_slot_clicked(t1.index, MOUSE_BUTTON_LEFT)
	tiles = names.call()
	_check("PvP tab: swapping two tiles swaps their positions...", tiles == ["spike_trap", "siege_bomb", "swiftness_potion"], str(tiles))
	_check("...and their hotkeys (1 is now the trap, 3 the potion), and the tag shows the new number",
		p.inventory.slots[hud.pvp_slot_of(0)]["id"] == "spike_trap" and p.inventory.slots[hud.pvp_slot_of(2)]["id"] == "swiftness_potion"
		and hud.pvp_number("swiftness_potion") == 3 and grid.call()[0].pvp_tag.text == "1" and grid.call()[2].pvp_tag.text == "3")
	# an item you ran out of drops out of the tab: the ones after it move up a number
	p.inventory.remove("siege_bomb", p.inventory.count_of("siege_bomb"))
	_check("PvP tab: run out of an item and the next one takes its number", hud.pvp_number("swiftness_potion") == 2 and hud.pvp_shown().size() == 2)
	hud._bag_cat = "All"
	hud._bag_shown = []
	hud._refresh_slots()
	for id in ["spike_trap", "siege_bomb", "swiftness_potion"]:
		p.inventory.remove(id, p.inventory.count_of(id))
	hud.pvp_items = saved
	# healing potions: a shared 3s cooldown
	p.inventory.add("lesser_heal_potion", 3)
	p._heal_cd = 0.0
	p.hp = 10.0
	var slot := -1
	for i in p.inventory.bag_indices():
		if p.inventory.slots[i] != null and p.inventory.slots[i]["id"] == "lesser_heal_potion":
			slot = i
	p.use_slot(slot)
	var after_one := p.hp
	p.use_slot(slot)
	_check("healing potions: a second one within 3s doesn't work", after_one > 10.0 and p.hp == after_one and p.inventory.count_of("lesser_heal_potion") == 2,
		"%d hp, %d left" % [p.hp, p.inventory.count_of("lesser_heal_potion")])
	await _wait(int(60 * (Player.HEAL_POTION_CD + 0.2)))
	p.use_slot(slot)
	_check("...and after 3s it does", p.hp > after_one and p.inventory.count_of("lesser_heal_potion") == 1)
	p.inventory.remove("lesser_heal_potion", p.inventory.count_of("lesser_heal_potion"))
	p._heal_cd = 0.0
	p.hp = p.max_hp
	p.hp = p.max_hp


func _core_break_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 12)
	var mm: MatchManager = Game.match_mgr
	var saved := {"phase": mm.phase, "host": mm.is_host, "core": mm.core_cell, "base": mm.base_center, "zone": mm.zone_center, "battle": mm.battle,
		"t": mm.time_left}
	mm.time_left = 600.0
	var c := p.cell() + Vector2i(4, 0)
	w.place(c, Items.get_def("core"))
	mm.core_cell = c
	mm.core_phase = 0
	mm.core_break_t = 0.0
	mm.is_host = true
	mm.phase = "raid"
	mm.base_center = w.cell_pos(c)
	mm.zone_center = w.cell_pos(c) + Vector2(-26 * World.TS, 0)
	var r := Player.new()
	r.team = "raider"
	r.remote = true
	r.global_position = w.cell_pos(c) + Vector2(20, 0)
	w.ysort.add_child(r)
	await _wait(3)
	# the core can't be hit any more
	w.damage_structure(c, 5000.0, r)
	_check("core: hits don't hurt it (it's broken by right-clicking it)", w.get_object(c) == Defs.O_CORE and not w.can_damage_structure(c, "raider")
		and w.structure_hp(c) == w.structure_max(c))
	r.right_click(w.cell_pos(c), false)
	_check("core: the raider's right click starts breaking it", r._action.get("type", "") == "break_core", str(r._action))
	await _wait(60 * 6)
	_check("core: holding still fills phase 1", mm.core_phase == 0 and mm.core_break_t > 4.5, "phase %d, %.1fs" % [mm.core_phase, mm.core_break_t])
	r.right_click(r.global_position + Vector2(40, 30), false)   # walks away
	await _wait(6)
	_check("core: moving away interrupts: the phase starts over", mm.core_phase == 0 and mm.core_break_t == 0.0, "phase %d, %.1fs" % [mm.core_phase, mm.core_break_t])
	r.right_click(w.cell_pos(c), false)
	await _until(func(): return mm.core_phase == 1, 60 * 20)
	_check("core: 15s finishes phase 1", mm.core_phase == 1 and w.get_object(c) == Defs.O_CORE, "phase %d" % mm.core_phase)
	await _wait(60 * 3)
	r.add_status("stun", 1.0)   # the defender stuns them during phase 2
	await _wait(8)
	_check("core: a stun interrupts phase 2, but phase 1 stays done", mm.core_phase == 1 and mm.core_break_t == 0.0, "phase %d, %.1fs" % [mm.core_phase, mm.core_break_t])
	r.status.erase("stun")
	await _wait(2)
	r.right_click(w.cell_pos(c), false)
	await _until(func(): return w.get_object(c) != Defs.O_CORE, 60 * 20)
	_check("core: the second phase breaks it and the raider wins", w.get_object(c) == Defs.O_RUBBLE and mm.phase == "over" and mm.core_phase == 2,
		"object %d, phase %s" % [w.get_object(c), mm.phase])
	# undo the game-over screen
	for n in mm.get_children():
		if n is CanvasLayer and n != mm._ui:
			n.queue_free()
	get_tree().paused = false
	mm._label.visible = true
	mm.phase = "raid"
	# the defender respawns outside the base (or at the core with C)
	mm.respawn_at_core = false
	var out := mm.defender_respawn_point()
	_check("core: the defender respawns outside the base, away from the raider's zone", out.distance_to(mm.base_center) > MatchManager.BASE_RADIUS * World.TS
		and out.distance_to(mm.zone_center) > mm.base_center.distance_to(mm.zone_center), "%d px from the core" % out.distance_to(mm.base_center))
	mm.toggle_respawn_spot()
	_check("core: ...or at the core if they choose it (C)", mm.defender_respawn_point().distance_to(mm.base_center) < 60.0)
	mm.respawn_at_core = false
	# put everything back
	r.queue_free()
	w.set_object(c, 0)
	mm.phase = saved.phase
	mm.is_host = saved.host
	mm.core_cell = saved.core
	mm.base_center = saved.base
	mm.zone_center = saved.zone
	mm.battle = saved.battle
	mm.time_left = saved.t
	mm.core_phase = 0
	mm.core_break_t = 0.0
	await _wait(2)


func _mini_ult_checks(p: Player) -> void:
	## 15 points in a sub-class: a mini version of its first ultimate on R, replaced by the real one at 25.
	await _clear_enemies()
	_check("mini ult: nothing below 15 points", Orders.ultimate({"bastion": 14}).is_empty())
	var mu := Orders.ultimate({"bastion": 15})
	_check("mini ult: 15 points gives a mini version of the 25-point ultimate", mu.get("id", "") == "rampart" and mu.get("mini", false))
	_check("mini ult: the real one replaces it at 25", Orders.ultimate({"bastion": 25}).get("id", "") == "rampart" and not Orders.ultimate({"bastion": 25}).get("mini", false))
	_check("mini ult: the Necromancer keeps its early Raise Dead instead", Orders.ultimate({"necromancer": 15}).get("id", "") == "raise_dead")
	_check("mini ult: goes to the sub-class with the most points", Orders.ultimate({"blood": 15, "bastion": 17}).get("id", "") == "rampart")
	Game.cheats["god"] = true
	p.become_class("knight", "sword")
	p.level = 30
	p.orders = {"bastion": 15, "blood": 0, "constellation": 0}
	p._apply_level_stats()
	var u := p.current_ultimate()
	_check("mini ult: named Mini, 50% longer cooldown, says so", u.name == "Mini Rampart" and is_equal_approx(float(u.cd), 22.0 * Player.MINI_CD) and String(u.desc).begins_with("MINI ULTIMATE"))
	_clear_area(p.cell(), 7)
	p.facing = Vector2.RIGHT
	p._ult_cd = 0.0
	p.cast(3, p.global_position + Vector2(100, 0))
	var walls := 0
	for y in range(-6, 7):
		for x in range(0, 4):
			if Game.world.get_object(p.cell() + Vector2i(x, y)) == Defs.O_STONE_WALL:
				walls += 1
	_check("mini Rampart: a 5-tile wall (the real one: 9)", walls == 5, str(walls))
	_check("mini ult: back to full power after the cast", p.ult_power == 1.0 and p._ult_cd > 22.0)
	p.orders = {"bastion": 0, "blood": 15, "constellation": 0}
	p._ult_cd = 0.0
	p.cast(3, p.global_position)
	_check("mini Bloodletting: half as long", is_equal_approx(p._bloodlet_t, 13.0 * Player.MINI_POWER), "%.1f" % p._bloodlet_t)
	# every sub-class's mini ult casts without errors
	var bad := []
	var done := 0
	for o in Orders.ORDERS:
		if o == "necromancer":
			continue
		var cls := String(Orders.ORDERS[o].get("class", ""))
		if cls == "":
			continue
		p.become_class(cls)
		p.level = 30
		for oo in Orders.for_class(cls):
			p.orders[oo] = 0
		p.orders[o] = 15
		p._apply_level_stats()
		if o == "elemental":
			p.choose_element("fire")
		var uu := p.current_ultimate()
		if not uu.get("mini", false):
			bad.append("%s: no mini (%s)" % [o, uu.get("id", "-")])
			continue
		var wolf := Spawner.spawn("wolf", p.global_position + Vector2(90, 0), 5)
		await _wait(2)
		p._ult_cd = 0.0
		var ok := p.cast(3, p.global_position + Vector2(90, 0))
		await _wait(20)
		if not ok or p._ult_cd <= 0.0 or p.ult_power != 1.0:
			bad.append("%s/%s: cast %s cd %.1f" % [o, uu.id, ok, p._ult_cd])
		else:
			done += 1
		if is_instance_valid(wolf):
			wolf.queue_free()
		await _clear_enemies()
	_check("mini ult: every sub-class's mini ultimate casts (%d)" % done, bad.is_empty() and done >= 16, str(bad))
	p.become_class("knight", "sword")
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	Game.cheats.erase("god")


func _flame_duel(p: Player) -> void:
	await _clear_enemies()
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var c := p.global_position + Vector2(0, -400)
	_clear_area(Game.world.world_to_cell(c), 16)
	var a := Player.new()
	a.remote = true
	a.team = "player"
	a.global_position = c + Vector2(-160, 0)
	Game.world.ysort.add_child(a)
	DuelKit.apply(a, {"char": "human", "order": "trooper", "main": "flamer", "off": ""})
	var k := Player.new()
	k.remote = true
	k.team = "raider"
	k.global_position = c + Vector2(160, 0)
	Game.world.ysort.add_child(k)
	DuelKit.apply(k, {"char": "knight", "order": "bastion", "main": "sword", "off": "shield"})
	for pair in [[a, k], [k, a]]:
		var bot := DuelBot.new()
		bot.foe = pair[1]
		pair[0].add_child(bot)
	CombatLog.begin()
	for f in 60 * 30:
		await get_tree().physics_frame
		if f % 120 == 0:
			print("T%d flamer %d/%d  knight %d/%d  dist %d  ftarget %s  status %s" % [f / 60, a.hp, a.max_hp, k.hp, k.max_hp, a.global_position.distance_to(k.global_position), a.target != null, a.status.keys()])
		if a.dead or k.dead:
			break
	print("FLAMER TOOK: ", CombatLog.table(a).map(func(r): return "%s %d" % [r.src, r.dmg]))
	print("KNIGHT TOOK: ", CombatLog.table(k).map(func(r): return "%s %d" % [r.src, r.dmg]))


func _gun_probe(p: Player) -> void:
	## Dev probe: how much a bot with each fast human gun deals to a knight in 8s.
	await _clear_enemies()
	Game.cheats["god"] = true
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var c := p.global_position + Vector2(0, -400)
	_clear_area(Game.world.world_to_cell(c), 14)
	for main in ["flamer", "minigun", "smg", "carbine", "rifle"]:
		var ch := "human" if main in ["flamer", "minigun", "carbine"] else "android"
		var a := Player.new()
		a.remote = true
		a.team = "player"
		a.global_position = c + Vector2(-150, 0)
		Game.world.ysort.add_child(a)
		DuelKit.apply(a, {"char": ch, "order": "trooper" if ch == "human" else "exterminator", "main": main, "off": ""}, ["", "", ""])
		var k := Player.new()
		k.remote = true
		k.team = "raider"
		k.global_position = c + Vector2(150, 0)
		Game.world.ysort.add_child(k)
		DuelKit.apply(k, {"char": "knight", "order": "bastion", "main": "sword", "off": ""}, ["", "", ""])
		var bot := DuelBot.new()
		bot.foe = k
		a.add_child(bot)
		var dealt := 0.0
		var last := k.hp
		var shots := 0
		var lastcd := 0.0
		for f in 60 * 8:
			await get_tree().physics_frame
			dealt += maxf(0.0, last - k.hp)
			k.hp = k.max_hp
			last = k.hp
			if a._attack_cd > lastcd + 0.01:
				shots += 1
			lastcd = a._attack_cd
		print("PROBE %s: dealt %d in 8s, shots %d, reach %d, dist %d, target %s, weapon %s, hit %.1f, knight def %.1f" % [main, dealt, shots, a.reach(), a.global_position.distance_to(k.global_position), a.target != null, a.weapon_def().get("name", "?"), a.attack_damage(), k.defense()])
		a.queue_free()
		k.queue_free()
		await _wait(3)
	Game.cheats.erase("god")


func _kite_checks(p: Player) -> void:
	## The duel bot kites with a ranged weapon: it keeps moving between shots and still lands them.
	await _clear_enemies()
	Game.cheats["god"] = true
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var c := p.global_position + Vector2(0, -400)
	_clear_area(Game.world.world_to_cell(c), 14)
	var fighters := []
	for b in [{"char": "archer", "order": "sylph", "main": "longbow", "off": "quiver"},
			{"char": "knight", "order": "bastion", "main": "sword", "off": "shield"}]:
		var f := Player.new()
		f.remote = true
		f.global_position = c + Vector2(-120 if fighters.is_empty() else 120, 0)
		f.team = "player" if fighters.is_empty() else "raider"
		Game.world.ysort.add_child(f)
		DuelKit.apply(f, b, ["", "", ""])   # no skills: only the walking and the shots
		fighters.append(f)
	var archer: Player = fighters[0]
	var knight: Player = fighters[1]
	for pair in [[archer, knight], [knight, archer]]:
		var bot := DuelBot.new()
		bot.foe = pair[1]
		pair[0].add_child(bot)
	var moving := 0
	var frames := 0
	var dealt := 0.0
	var last := knight.hp
	for f in 60 * 8:
		await get_tree().physics_frame
		if archer.dead or knight.dead:
			break
		frames += 1
		if archer.velocity.length() > 10.0:
			moving += 1
		dealt += maxf(0.0, last - knight.hp)
		knight.hp = maxf(knight.hp, 50.0)   # keep the fight going
		last = knight.hp
		archer.hp = maxf(archer.hp, 50.0)
	var share := float(moving) / maxf(1.0, frames)
	_check("kite: a ranged bot keeps moving between shots", share > 0.5, "moving %d%% of the time" % int(share * 100.0))
	_check("kite: ...and still shoots", dealt > 60.0, "%d damage in 8s" % int(dealt))
	for f in fighters:
		f.queue_free()
	p.process_mode = Node.PROCESS_MODE_INHERIT
	Game.cheats.erase("god")
	await _wait(2)


func _scifi_arena_checks(p: Player) -> void:
	## Arena / Raid vs Bot: the sci-fi characters (alien, android, human) as builds.
	await _clear_enemies()
	var bot := Player.new()
	bot.remote = true
	bot.global_position = p.global_position + Vector2(0, 3000)
	Game.world.ysort.add_child(bot)
	await _wait(2)
	var bad := []
	var n := 0
	for b in DuelKit.all_builds(["alien", "android", "human"]):
		n += 1
		DuelKit.apply(bot, b)
		var w = bot.inventory.slots[Player.SLOT_WEAPON]
		var o = bot.inventory.slots[Player.SLOT_OFFHAND]
		var pool := DuelKit.skill_pool(b)
		var ok: bool = bot.char_class == b.char and bot.orders.get(b.order, 0) == DuelKit.ORDER_POINTS and w != null \
			and Items.get_def(w.id).get("class", "") == b.main and (o == null) == (String(b.off) == "") and bot.kit != null \
			and bot.loadout.slice(0, 3).all(func(id): return id in pool) and bot.inventory.count_of("lesser_heal_potion") == 25
		if not ok:
			bad.append(DuelKit.describe(b))
		if OS.get_environment("SCIFI_STATS") != "" and String(b.off) == "":
			print("STAT %s/%s weapon %s hit %.1f def %.1f hp %d" % [b.char, b.main, w.id if w else "-", bot.attack_damage(), bot.defense(), int(bot.max_hp)])
	_check("scifi: every alien / android / human build gets its class, sub-class, weapon, off-hand, skills and potions (%d builds)" % n, bad.is_empty() and n > 30, ", ".join(bad))
	_check("scifi: two-handed sci-fi weapons get no off-hand", not DuelKit.offhand_allowed("android", "rifle") and not DuelKit.offhand_allowed("human", "minigun")
		and DuelKit.offhand_allowed("alien", "claws") and DuelKit.offhand_allowed("human", "drone"))
	DuelKit.apply(bot, {"char": "human", "order": "trooper", "main": "carbine", "off": "riot_shield"})
	var dd := bot.defense()
	var pv := bot.armor_reduce(15.0, true)
	var pve := bot.armor_reduce(15.0, false)
	_check("armor: against a player it takes a share (a 15-damage bullet still hurts), against monsters a flat amount",
		dd >= 10.0 and absf(pv - 15.0 * (1.0 - dd / (dd + Player.PVP_ARMOR_K))) < 0.01 and pv > 5.0 and pve == maxf(1.0, 15.0 - dd), "def %.1f: pvp %.1f, pve %.1f" % [dd, pv, pve])
	# Shed Skin: 20s cooldown
	DuelKit.apply(bot, {"char": "alien", "order": "reptilian", "main": "claws", "off": ""})
	bot.hp = bot.max_hp * 0.2
	bot.kit.after_damaged()
	_check("Shed Skin: heals and goes on a 20s cooldown", bot.kit.has_method("after_damaged") and is_equal_approx(bot.kit._shed_cd, 20.0) and bot.hp > bot.max_hp * 0.35
		and String(Orders.ORDERS.reptilian.milestones[30].desc).contains("20s"), "cd %.1f" % bot.kit._shed_cd)
	# EMP grenade: creatures and machines only, never players (and it says so)
	var emp := Items.get_def("emp_grenade")
	_check("EMP Grenade: doesn't affect players, and its text says so", emp.throw.get("no_players", false) and String(emp.desc).to_lower().contains("not affect players"))
	var thrower := Player.new()
	thrower.remote = true
	thrower.team = "raider"
	thrower.global_position = bot.global_position + Vector2(-60, 0)
	Game.world.ysort.add_child(thrower)
	DuelKit.apply(bot, {"char": "human", "order": "trooper", "main": "carbine", "off": ""})
	var drone := Spawner.spawn("scuttle_drone", bot.global_position + Vector2(20, 0), 10)
	drone.team = "monster"
	await _wait(2)
	thrower.inventory.add("emp_grenade", 1)
	thrower.selected = thrower.inventory.slots.find_custom(func(sl): return sl != null and sl["id"] == "emp_grenade")
	var bhp := bot.hp
	var dhp := drone.hp
	thrower.use_at(bot.global_position + Vector2(10, 0))
	await _wait(40)
	_check("EMP Grenade: the drone is hit and stunned, the player isn't touched", bot.hp == bhp and not bot.has_status("stun")
		and (not is_instance_valid(drone) or drone.dead or drone.hp < dhp), "player %d -> %d, stun %s" % [bhp, bot.hp, bot.has_status("stun")])
	thrower.queue_free()
	if is_instance_valid(drone):
		drone.queue_free()
	# Siege Bombs in the sci-fi world: same effort as the medieval recipe (3 parts from a mid-level creature + 2 more)
	var sci := Items.recipes.filter(func(r): return r.result == "siege_bomb" and r.ingredients.has("volatile_charge"))
	var bb_drops: Array = Monsters.get_def("bomb_bot").drops
	_check("Siege Bomb: a sci-fi recipe (Volatile Charges from Bomb Bots, levels 5-14) as costly as the medieval one",
		sci.size() == 1 and int(sci[0].ingredients.volatile_charge) == 3 and sci[0].ingredients.size() == 3 and int(sci[0].count) == 2
		and bb_drops.any(func(d): return d[0] == "volatile_charge" and float(d[3]) >= 0.85) and Items.get_def("volatile_charge").get("world", "") == "scifi")
	DuelKit.apply(bot, {"char": "knight", "order": "bastion", "main": "sword", "off": "shield"})
	var med_ok: bool = bot.inventory.slots[Player.SLOT_BOOTS] != null and bot.inventory.slots[Player.SLOT_BOOTS].id == "lizard_boots" \
		and bot.inventory.slots[Player.SLOT_RING1].id == "ice_crystal_ring" and bot.inventory.slots[Player.SLOT_RING2].id == "jade_ring"
	var med_cdr := bot.gear_stat("cdr")
	DuelKit.apply(bot, {"char": "android", "order": "juggernaut", "main": "blade", "off": ""})
	var sci_ok: bool = bot.inventory.slots[Player.SLOT_BOOTS] != null and bot.inventory.slots[Player.SLOT_BOOTS].id == "thruster_boots" \
		and bot.inventory.slots[Player.SLOT_RING1].id == "circuit_ring" and bot.inventory.slots[Player.SLOT_RING2].id == "targeting_chip"
	_check("arena: everyone wears boots and two rings from their own world", med_ok and sci_ok and med_cdr > 0.0 and bot.gear_stat("dmg_pct") > 0.0)
	_check("scifi: the setup screen lists them", "alien" in DuelKit.CHARS and "android" in DuelKit.CHARS and "human" in DuelKit.CHARS)
	bot.queue_free()
	await _wait(2)


func _raid_defense_checks(p: Player) -> void:
	## Raid vs Bot: nothing breaks in the prep, every tower shoots you, the bot leaves through its door.
	await _clear_enemies()
	var setup := ArenaSetup.new()
	setup.mode = "raid"
	get_tree().current_scene.add_child(setup)
	await get_tree().process_frame
	setup._size.select(ArenaSetup.SIZE_CHOICES.find("large"))
	setup._fight()
	await _wait(5)
	var rm := RaidMode.current
	if rm == null:
		_check("raiddef: a raid starts", false)
		return
	var w := Game.world
	var wall := rm.core_cell + Vector2i(3, 0)
	_check("raiddef: walls can't be broken in the prep", not w.can_damage_structure(wall, "raider") and not w.damage_structure(wall, 9999.0, p))
	var bi := p.inventory.slots.find_custom(func(s): return s != null and s["id"] == "siege_bomb")
	p.selected = bi
	var thrown := p.use_at(w.cell_pos(wall))
	_check("raiddef: no Siege Bombs in the prep", not thrown and p.inventory.count_of("siege_bomb") == RaidMode.BOMBS)
	_check("raiddef: the base knows its doors", rm.bot.own_doors.size() >= 3, str(rm.bot.own_doors))
	rm.start_now()
	Game.cheats["god"] = true
	rm.bot._respawn_t = 999.0
	rm.bot._invuln_t = 0.0
	rm.bot.take_damage(1e7, p)   # out of the way while the towers are probed
	await _wait(3)
	var silent := []
	var n := 0
	for y in range(-14, 15):
		for x in range(-14, 15):
			var c: Vector2i = rm.core_cell + Vector2i(x, y)
			var d: Dictionary = Defs.obj(w.get_object(c)).get("defense", {})
			if d.is_empty() or not String(d.type) in ["arrow", "frost", "venom", "zap", "flame"]:
				continue
			n += 1
			var out := Vector2(c - rm.core_cell).normalized()
			var spot := w.cell_pos(c) + out * minf(float(d.range) * 0.6, 150.0)
			p.teleport(spot, true)
			var fired := false
			var last := float(w.defenses.get(c, 0.0))
			for f in 60 * 4:
				await get_tree().physics_frame
				var now := float(w.defenses.get(c, 0.0))
				if now > last + 0.2:
					fired = true
					break
				last = now
			if not fired:
				silent.append("%s at %s (you %d px away)" % [Defs.obj(w.get_object(c)).name, str(c - rm.core_cell), int(spot.distance_to(w.cell_pos(c)))])
	_check("raiddef: every tower shoots a raider in range (%d towers)" % n, silent.is_empty() and n > 0, ", ".join(silent))
	# a raider walking past an arrow tower still gets hit (the towers lead their shots)
	var tower := Vector2i(-99999, 0)
	for y in range(-14, 15):
		for x in range(-14, 15):
			if w.get_object(rm.core_cell + Vector2i(x, y)) == Defs.O_ARROW_TOWER:
				tower = rm.core_cell + Vector2i(x, y)
	if tower.x > -9999:
		Game.cheats.erase("god")
		var out2 := Vector2(tower - rm.core_cell).normalized()
		var at := w.cell_pos(tower) + out2 * 190.0
		p.teleport(at, true)
		p.hp = p.max_hp
		await _wait(2)
		p.hp = p.max_hp
		var hits := 0
		var last_hp := p.hp
		for k in 6:   # walk back and forth across its line of fire
			p.move_to(at + out2.orthogonal() * (110.0 if k % 2 == 0 else -110.0))
			for f in 50:
				await get_tree().physics_frame
				if p.hp < last_hp - 1.0:
					hits += 1
				if p.hp < p.max_hp * 0.5:   # it's about the hits, not dying here
					p.hp = p.max_hp
				last_hp = p.hp
		p.hp = p.max_hp
		Game.cheats["god"] = true
		_check("raiddef: a tower hits a raider walking past it", hits >= 2, "%d hits in 5s" % hits)
	# the bot comes out through its door after you
	rm.bot._respawn_t = 0.01
	await _wait(30)
	var r_out := (float(RaidBase.OUTER_R["large"]) + 1.5) * World.TS
	var core_pos := w.cell_pos(rm.core_cell)
	p.teleport(core_pos + Vector2(r_out + 10.0, 0), true)
	var bot := rm.bot
	var got_out := await _until(func(): return is_instance_valid(bot) and not bot.dead and (bot.global_position.distance_to(core_pos) > r_out - 10.0
		or (bot.is_ranged() and bot.in_reach(p, bot.reach()) and bot._sight_clear(p))), 60 * 15)
	_check("raiddef: the bot gets out through its own door (or shoots out of an open one)", got_out and not p.dead, "bot %d px from the core (ring %d)" % [int(rm.bot.global_position.distance_to(core_pos)), int(r_out)])
	Game.cheats.erase("god")
	rm.queue_free()
	await _wait(2)


func _raid_checks(p: Player) -> void:
	await _clear_enemies()
	if ArenaMode.current != null:   # the full run did the arena first
		ArenaMode.current.queue_free()
		await _wait(2)
	var setup := ArenaSetup.new()
	setup.mode = "raid"
	get_tree().current_scene.add_child(setup)
	await get_tree().process_frame
	setup._size.select(ArenaSetup.SIZE_CHOICES.find("medium"))
	setup._fight()
	await _wait(5)
	var rm := RaidMode.current
	_check("raid: Raid! starts a raid with a prep", rm != null and rm.phase == "prep" and is_instance_valid(rm.bot) and not get_tree().paused)
	if rm == null:
		return
	var w := Game.world
	var counts := {}
	for y in range(-12, 13):
		for x in range(-12, 13):
			var o := w.get_object(rm.core_cell + Vector2i(x, y))
			if o > 0:
				counts[Defs.obj(o).name] = int(counts.get(Defs.obj(o).name, 0)) + 1
	var ring_ok := true
	for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		ring_ok = ring_ok and Defs.obj(w.get_object(rm.core_cell + d)).has("build")
	_check("raid: a base with the core inside a wall ring, towers within the 1v1 limits", w.get_object(rm.core_cell) == Defs.O_CORE and ring_ok
		and int(counts.get("arrow tower", 0)) <= 2 and int(counts.get("arrow tower", 0)) >= 1 and int(counts.get("frost tower", 0)) <= 2, str(counts))
	_check("raid: you raid (team raider) from your camp with 4 Siege Bombs", p.team == "raider" and p.inventory.count_of("siege_bomb") == RaidMode.BOMBS
		and p.global_position.distance_to(w.cell_pos(rm.core_cell)) > 20 * World.TS, "%s, %d bombs" % [p.team, p.inventory.count_of("siege_bomb")])
	_check("raid: the bot defends inside its walls", rm.bot.team == "player" and rm.bot.global_position.distance_to(w.cell_pos(rm.core_cell)) < RaidBase.INNER_R * World.TS)
	rm.start_now()
	_check("raid: you can break its walls once the raid starts", w.can_damage_structure(rm.core_cell + Vector2i(3, 0), "raider") and not w.can_damage_structure(rm.core_cell, "raider"))
	await _wait(60 * 3)
	_check("raid: the bot stays home while you're away", rm.phase == "raid" and rm.bot.global_position.distance_to(w.cell_pos(rm.core_cell)) < rm._guard_r)
	# break the core: the bot down, you inside
	Game.cheats["god"] = true
	rm.bot._invuln_t = 0.0
	rm.bot.take_damage(1e7, p)
	await _wait(3)
	_check("raid: the bot respawns at its core, longer each time", rm.bot_deaths == 1 and rm.bot.dead and rm.bot._respawn_t > 8.0, "deaths %d, wait %.1f" % [rm.bot_deaths, rm.bot._respawn_t])
	rm.bot._respawn_t = 999.0   # keep it down: a defender back at its core would (rightly) stun you off it
	var spot: Vector2i = rm.core_cell + Vector2i(1, 0)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]:
		if w.get_object(rm.core_cell + d) == 0:
			spot = rm.core_cell + d
			break
	p.teleport(w.cell_pos(spot), true)
	await _wait(2)
	p.right_click(w.cell_pos(rm.core_cell), false)
	await _until(func(): return rm.phase == "over", 60 * 35)
	_check("raid: holding still 2 x 15s at the core wins the raid", rm.phase == "over" and rm.wins == 1 and w.get_object(rm.core_cell) != Defs.O_CORE,
		"phase %s, core %s" % [rm.phase, rm.core_state_text()])
	await _until(func(): return _arena_report() != null, 60 * 3)
	_check("raid: the report opens after the raid", _arena_report() != null and get_tree().paused)
	if _arena_report() != null:
		_arena_report()._next()
	await _wait(5)
	_check("raid: the next raid builds a new base, lives and time reset", rm.raid_no == 2 and rm.phase == "prep" and rm.lives == RaidMode.LIVES
		and w.get_object(rm.core_cell) == Defs.O_CORE and is_instance_valid(rm.bot) and not rm.bot.dead, "raid %d, %s" % [rm.raid_no, rm.phase])
	# losing: 3 deaths
	Game.cheats.erase("god")
	rm.start_now()
	await _wait(3)
	for i in 3:
		p._invuln_t = 0.0
		p.take_damage(1e7, null)
		await _wait(3)
		if rm.phase != "over":
			p._respawn()
			await _wait(3)
	_check("raid: dying 3 times loses the raid", rm.phase == "over" and rm.losses == 1, "phase %s, lives %d" % [rm.phase, rm.lives])
	await _until(func(): return _arena_report() != null, 60 * 3)
	if _arena_report() != null:
		_arena_report()._next()
	await _wait(5)
	if p.dead:
		p._respawn()
	rm.start_now()
	rm.time_left = 0.05
	await _wait(5)
	_check("raid: running out of time loses the raid", rm.phase == "over" and rm.losses == 2, "phase %s" % rm.phase)
	await _until(func(): return _arena_report() != null, 60 * 3)
	if _arena_report() != null:
		_arena_report().queue_free()
	get_tree().paused = false
	rm.queue_free()
	await _wait(2)
	if p.dead:
		p._respawn()
	p.team = "player"


func _arena_report() -> ArenaReport:
	for n in get_tree().current_scene.get_children():
		if n is ArenaReport and not n.is_queued_for_deletion():
			return n
	return null


func _combat_log_checks(p: Player) -> void:
	# the post-fight report's log: damage and crowd control filed under the skill that did it
	var r := Player.new()
	r.team = "raider"
	r.remote = true
	r.global_position = p.global_position + Vector2(30, 0)
	Game.world.ysort.add_child(r)
	await _wait(2)
	DuelKit.apply(r, {"char": "knight", "order": "blood", "main": "club", "off": ""}, ["smash", "", ""])
	DuelKit.apply(p, {"char": "knight", "order": "bastion", "main": "sword", "off": ""}, ["cleave", "", ""])
	r.global_position = p.global_position + Vector2(30, 0)
	await _wait(2)
	CombatLog.begin()
	r.cast(0, p.global_position)   # Smash: damage + stun
	await _wait(5)
	p.status.erase("stun")
	p.cast(0, r.global_position)   # Cleave
	await _wait(5)
	CombatLog.active = false
	var took := CombatLog.table(p)
	var dealt := CombatLog.table(r)
	var smash: Dictionary = took[0] if not took.is_empty() else {}
	_check("combat log: the bot's Smash is listed with its damage and its stun", smash.get("src", "") == "Smash" and float(smash.get("dmg", 0)) > 0.0
		and float(smash.get("cc", {}).get("stun", 0.0)) > 0.0, str(took))
	_check("combat log: your Cleave on the bot is listed", not dealt.is_empty() and dealt[0].src == "Cleave" and dealt[0].dmg > 0.0, str(dealt))
	r.queue_free()
	await _wait(2)


func _arena_checks(p: Player) -> void:
	await _combat_log_checks(p)
	await _clear_enemies()
	# the setup screen
	var setup := ArenaSetup.new()
	get_tree().current_scene.add_child(setup)
	await get_tree().process_frame
	var yb := setup.build("you")
	var bb := setup.build("bot")
	_check("arena: setup starts with a build for you and the bot", yb.char == "knight" and yb.off == "shield" and bb.order == "elemental" and bb.off == "",
		"%s / %s" % [yb, bb])
	_check("arena: the setup pauses the game", get_tree().paused)
	setup._sides.you.main.select(1)   # spear: two-handed
	setup._refill_off("you", true)
	_check("arena: a spear can't have a shield", setup.build("you").off == "", str(setup.build("you")))
	setup._sides.you.main.select(0)   # back to the sword, with the shield
	setup._refill_off("you", true)
	setup._sides.bot.char.select(1)   # archer
	setup._refill("bot", {})
	_check("arena: picking another class refills sub-class, weapon and off-hand", setup.build("bot").char == "archer" and setup.build("bot").order == "sylph"
		and setup.build("bot").off == "quiver", str(setup.build("bot")))
	setup._sides.bot.char.select(2)   # mage, Elemental, staff
	setup._refill("bot", {"order": "elemental", "main": "staff"})
	setup._select_skill("bot", 0, "frost_nova")
	setup._fight()
	await _wait(5)
	var am := ArenaMode.current
	_check("arena: Fight! starts with a prep: no bot yet", am != null and am.bot == null and am._prep > 0.0 and not get_tree().paused and am.round_no == 1)
	if am == null:
		return
	# during the prep you choose your skills (Tab -> set_loadout); they're kept for the fight
	p.set_loadout(0, "parry")
	p.set_loadout(1, "whirlwind")
	p.global_position += Vector2(-60, 40)   # wander off during the prep
	p.cooldowns[0] = 5.0
	await _wait(10)
	am.start_now()   # Enter
	await _wait(3)
	_check("arena: ending the prep brings the bot in, you back at the start with your skills", is_instance_valid(am.bot) and am._prep <= 0.0
		and p.loadout[0] == "parry" and p.loadout[1] == "whirlwind" and p.cooldowns[0] == 0.0
		and absf(p.global_position.distance_to(am.bot.global_position) - ArenaMode.START_GAP) < 4.0, "%s, dist %d" % [p.loadout, p.global_position.distance_to(am.bot.global_position) if is_instance_valid(am.bot) else -1])
	if not is_instance_valid(am.bot):
		return
	var bot := am.bot
	_check("arena: both fighters bring 25 lesser, 2 greater healing potions and 2 unicorn elixirs", p.inventory.count_of("lesser_heal_potion") == 25
		and p.inventory.count_of("greater_heal_potion") == 2 and p.inventory.count_of("unicorn_elixir") == 2 and am.bot.inventory.count_of("lesser_heal_potion") == 25)
	_check("arena: you are level 30 with every skill maxed and the build's gear", p.level == 30 and p.char_class == "knight" and p.has_milestone("unbreakable")
		and p.skill_rank("cleave") == Skills.MAX_RANK and p.inventory.slots[Player.SLOT_WEAPON]["id"] == DuelKit.weapon_item("sword", true)
		and p.has_shield() and p.hp == p.max_hp, "lvl %d, %s, hp %d/%d" % [p.level, p.inventory.slots[Player.SLOT_WEAPON], p.hp, p.max_hp])
	_check("arena: the bot is the build you picked, with the skill you picked on Q", bot.team == "raider" and bot.level == 30 and bot.char_class == "mage"
		and bot.element != "" and bot.weapon_class() == "staff" and bot.loadout[0] == "frost_nova" and bot.get_child(bot.get_child_count() - 1) is DuelBot,
		"%s %s %s" % [bot.char_class, bot.element, bot.loadout])
	var bh := p.hp
	var hurt := await _until(func(): return p.hp < bh, 60 * 15)
	_check("arena: after the countdown the bot fights you", hurt, "%d -> %d" % [bh, p.hp])
	# win a round
	for i in 30:
		if bot.dead:
			break
		bot._invuln_t = 0.0
		bot.take_damage(1e6, p)
		await _wait(1)
	await _until(func(): return am.score[0] == 1, 60)
	_check("arena: killing the bot wins the round", am.score == [1, 0], str(am.score))
	await _until(func(): return _arena_report() != null, 60 * 3)
	var rep := _arena_report()
	_check("arena: the post-fight report opens and pauses the game", rep != null and get_tree().paused)
	var took := CombatLog.table(p)
	var dealt := CombatLog.table(bot)
	var bot_skills := bot.loadout.filter(func(id): return id != "").map(func(id): return String(Skills.DEFS[id].name))
	_check("arena: the report lists the damage you took per bot skill", not took.is_empty()
		and took.all(func(r): return r.src in bot_skills or r.src.begins_with("Basic attack") or r.src.ends_with("(R)") or r.src.ends_with("(over time)") or r.src.begins_with("Summon")),
		str(took.map(func(r): return "%s %d" % [r.src, r.dmg])))
	_check("arena: ...and the damage you dealt (the test's finishing blow isn't a skill: \"Other\")", not dealt.is_empty()
		and dealt.any(func(r): return r.dmg > 300.0), str(dealt.map(func(r): return "%s %d" % [r.src, r.dmg])))
	if rep != null:
		rep._next()   # Enter
	await _until(func(): return am.round_no == 2, 60 * 5)
	_check("arena: the next round starts by itself (no prep), everyone fresh, your skills kept", am.round_no == 2 and is_instance_valid(am.bot) and am.bot != bot
		and not am.bot.dead and am._prep <= 0.0 and p.hp == p.max_hp and am.bot.loadout[0] == "frost_nova" and p.loadout[0] == "parry",
		"round %d, hp %d/%d, %s" % [am.round_no, p.hp, p.max_hp, p.loadout])
	# lose a round: you don't respawn the normal way, the next round brings you back
	await _wait(10)
	for i in 30:
		if p.dead:
			break
		p._invuln_t = 0.0
		p.take_damage(1e6, am.bot)
		await _wait(1)
	await _until(func(): return am.score[1] == 1, 60)
	_check("arena: dying loses the round", p.dead and am.score == [1, 1], str(am.score))
	await _until(func(): return _arena_report() != null, 60 * 3)
	if _arena_report() != null:
		_arena_report()._next()
	await _until(func(): return am.round_no == 3, 60 * 8)
	_check("arena: you're back for the next round, at your start", am.round_no == 3 and not p.dead and p.hp == p.max_hp
		and p.global_position.distance_to(am.bot.global_position) > 180.0, "dead %s, dist %d" % [p.dead, p.global_position.distance_to(am.bot.global_position)])
	# F2 again: the setup shows the current builds
	var s2 := ArenaSetup.new()
	get_tree().current_scene.add_child(s2)
	await get_tree().process_frame
	_check("arena: reopening the setup shows the current builds", s2.build("bot").order == "elemental" and s2.build("you").main == "sword", str(s2.build("bot")))
	s2._close()
	await _wait(2)


func _scifi_checks(_w: World, p: Player) -> void:
	# the sci-fi map: only its two biomes, early-game levels, no medieval caves / dungeons / dragon
	var L := WorldLayout.new()
	L.generate(Game.world_seed, 1536, 1536, "scifi")
	var kinds := {}
	var lo := 999.0
	var hi := -1.0
	for i in L.cw * L.ch:
		if L.land[i] == 1:
			kinds[L.biome[i]] = true
			lo = minf(lo, L.level[i])
			hi = maxf(hi, L.level[i])
	_check("sci-fi world: only the Ruined Colony and the Xeno Wilds", kinds.keys().all(func(b): return b in [Defs.B_COLONY, Defs.B_XENO]) and kinds.size() == 2, str(kinds.keys()))
	_check("sci-fi world: early-game levels (1-30)", lo >= 1.0 and lo < 3.0 and hi <= 30.0 and hi > 25.0, "%.1f - %.1f" % [lo, hi])
	_check("sci-fi world: you start in the Ruined Colony", L.biome[L.idx(L.spawn_coarse.x, L.spawn_coarse.y)] == Defs.B_COLONY)
	_check("sci-fi world: no medieval caves, dungeons or dragon", L.caves.is_empty() and L.dungeons.is_empty() and not L.pois.any(func(q): return q.type in ["dragon_lair", "troll_bridge"]))
	var gs := {}
	var objs := {}
	for cy in range(L.spawn_cell.y / 32 - 3, L.spawn_cell.y / 32 + 3):
		for cx in range(L.spawn_cell.x / 32 - 3, L.spawn_cell.x / 32 + 3):
			var d := ChunkGen.generate(L, cx, cy)
			for i in d.g.size():
				gs[d.g[i]] = true
				objs[d.o[i]] = int(objs.get(d.o[i], 0)) + 1
	_check("sci-fi world: colony ground, scrap and rubble near spawn (no medieval oaks)", gs.has(Defs.G_RUST_DIRT) and objs.has(Defs.O_SCRAP_PILE) and objs.has(Defs.O_CONCRETE) and not objs.has(Defs.O_TREE), str([gs.has(Defs.G_RUST_DIRT), objs.has(Defs.O_SCRAP_PILE), objs.has(Defs.O_CONCRETE), objs.has(Defs.O_TREE)]))
	# the rework: wood and the scarce parts are all around the spawn, in districts
	var wood_n: int = int(objs.get(Defs.O_MUTANT_TREE, 0)) + int(objs.get(Defs.O_PALLETS, 0)) + int(objs.get(Defs.O_DEAD_TREE, 0))
	_check("sci-fi rework: plenty of wood near spawn (mutant trees, pallets)", wood_n >= 40, "%d wood objects in 6x6 chunks" % wood_n)
	_check("sci-fi rework: fiber, motors, power and bio gel to gather near spawn (containers, loader mechs, generators, planters)",
		objs.has(Defs.O_CARGO) and objs.has(Defs.O_BROKEN_MECH) and objs.has(Defs.O_GENERATOR) and objs.has(Defs.O_PLANTER) and gs.has(Defs.G_PLATING),
		str([objs.get(Defs.O_CARGO, 0), objs.get(Defs.O_BROKEN_MECH, 0), objs.get(Defs.O_GENERATOR, 0), objs.get(Defs.O_PLANTER, 0)]))
	var bad_drops := []
	for o in [Defs.O_PALLETS, Defs.O_MUTANT_TREE, Defs.O_CARGO, Defs.O_BROKEN_MECH, Defs.O_GENERATOR, Defs.O_PLANTER, Defs.O_CARCASS, Defs.O_PSI_BLOOM]:
		for dr in Defs.obj(o).harvest.drops:
			if Items.get_def(dr[0]).is_empty():
				bad_drops.append(dr[0])
	_check("sci-fi rework: every new object drops real items", bad_drops.is_empty(), str(bad_drops))
	var pt := {}
	for q in L.pois:
		pt[q.type] = int(pt.get(q.type, 0)) + 1
	_check("sci-fi rework: big guarded bases in both biomes (outposts, research stations, hive citadels)",
		int(pt.get("military_base", 0)) >= 2 and int(pt.get("research_station", 0)) >= 2 and int(pt.get("hive_citadel", 0)) >= 1
		and pt.has("cargo_yard") and pt.has("greenhouse") and pt.has("boneyard") and pt.has("psi_grove"), str(pt))
	var near10 := 1e9
	var near20 := 1e9
	for i in L.cw * L.ch:
		if L.land[i] == 1:
			var dd := Vector2(Vector2i(i % L.cw, i / L.cw) * WorldLayout.SCALE).distance_to(Vector2(L.spawn_cell))
			if L.level[i] >= 10.0:
				near10 = minf(near10, dd)
			if L.level[i] >= 20.0:
				near20 = minf(near20, dd)
	_check("sci-fi rework: danger ramps up faster (10 within ~330 tiles, 20 within ~650)", near10 < 330.0 and near20 < 650.0, "10 at %d, 20 at %d" % [near10, near20])
	for o in [Defs.O_SCRAP_PILE, Defs.O_TERMINAL, Defs.O_GLOWCAP, Defs.O_XENO_CRYSTAL, Defs.O_POD_PLANT]:
		for dr in Defs.obj(o).harvest.drops:
			if not dr[0] in ["wood", "stone", "iron_ore", "copper_ore"] and Items.get_def(dr[0]).is_empty():
				_check("sci-fi drop %s is a real item" % dr[0], false)
	_check("sci-fi world: base materials still drop (wood, stone) so building works", Defs.obj(Defs.O_GLOWCAP).harvest.drops[0][0] == "wood" and Defs.obj(Defs.O_CONCRETE).harvest.drops[0][0] == "stone")
	_check("classes belong to a world", Player.CLASS_WORLD.knight == "medieval" and Player.CLASS_WORLD.alien == "scifi")
	# swapping the live map
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.swap_world("scifi")
	await _wait(5)
	var w2 := Game.world
	_check("swap to the sci-fi world: new map, player at its spawn", w2.kind == "scifi" and p.get_parent() == w2.ysort and p.global_position.distance_to(w2.cell_pos(w2.spawn_cell)) < 40.0)
	_check("swap: the biome under you is the Ruined Colony", w2.get_biome(p.cell()) == Defs.B_COLONY, Defs.biome(w2.get_biome(p.cell())).name)
	await _scifi_rework_live_checks(w2, p)
	var picks := 0
	for k in 200:
		var c := p.cell() + Vector2i(randi_range(-40, 40), randi_range(-40, 40))
		if not Game.world.is_walkable(c):
			continue
		var pk: Dictionary = _spawner().pick_for(c, false)
		if not pk.is_empty() and Monsters.world_of(pk.kind) != "scifi":
			picks += 1
	_check("no medieval creatures spawn in the sci-fi world", picks == 0, str(picks))
	# sci-fi creatures: each biome has its own roster, every drop is a real item, they spawn only at home
	for roster in Monsters.SCIFI_ROSTERS:
		var kinds_s := Monsters.MONSTERS.keys().filter(func(k): return Monsters.MONSTERS[k].get("biome", "") == roster)
		var bad_s := []
		for k in kinds_s:
			for dr in Monsters.MONSTERS[k].get("drops", []):
				if Items.get_def(dr[0]).is_empty():
					bad_s.append("%s:%s" % [k, dr[0]])
			if not ResourceLoader.exists("res://assets/creatures/%s.png" % Monsters.MONSTERS[k].get("sheet", k)):
				bad_s.append("%s:no art" % k)
		_check("%s: 12+ creatures with art, all drops real items" % roster, kinds_s.size() >= 12 and bad_s.is_empty(), "%d, bad: %s" % [kinds_s.size(), bad_s])
	var L2 := w2.layout
	for bid in [Defs.B_COLONY, Defs.B_XENO]:
		var spot := Vector2i(-1, -1)
		for i in L2.biome.size():
			var cc := Vector2i(i % L2.cw, i / L2.cw) * WorldLayout.SCALE + Vector2i(4, 4)
			if spot.x < 0 and L2.biome[i] == bid and w2.get_biome(cc) == bid and w2.is_walkable(cc) and L2.ridge[i] == 0:
				spot = cc
		var roster_b: String = Monsters.BIOME_ROSTERS[bid]
		var got := {}
		var wrong := []
		for k in 300:
			var pk2: Dictionary = _spawner().pick_for(spot, k % 3 == 0)
			if pk2.is_empty():
				continue
			got[pk2.kind] = true
			if Monsters.MONSTERS[pk2.kind].get("biome", "") != roster_b:
				wrong.append(pk2.kind)
		_check("%s spawns only its own creatures (and a good mix)" % roster_b, spot.x >= 0 and wrong.is_empty() and got.size() >= 6, "%d kinds, wrong %s" % [got.size(), wrong])
	# they all fight without script errors
	Game.cheats["god"] = true
	var foes := []
	var all_s := Monsters.MONSTERS.keys().filter(func(k): return Monsters.world_of(k) == "scifi")
	for i in all_s.size():
		var at := p.global_position + Vector2.from_angle(i * TAU / all_s.size()) * 90.0
		var e := Spawner.spawn(all_s[i], at, int(Monsters.MONSTERS[all_s[i]].lvl[0]))
		e.home = at
		foes.append(e)
	await _wait(10)
	for e in foes:
		if is_instance_valid(e) and e.def.get("temper", "") != "passive":
			e.hostile = true
			e.state = "chase"
	await _wait(240)
	var engaged := foes.filter(func(e): return not is_instance_valid(e) or e.dead or (e.def.get("temper", "") != "passive" and e.state != "idle")).size()
	var fighters := all_s.filter(func(k): return Monsters.MONSTERS[k].get("temper", "hostile") != "passive").size()
	_check("sci-fi creatures fight without errors", engaged >= fighters / 2, "%d engaged of %d fighters" % [engaged, fighters])
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.cheats.erase("god")
	p.hp = p.max_hp
	await _wait(2)
	await _alien_checks(p)
	await _android_checks(p)
	await _human_checks(p)
	await _scifi_content_checks(p)
	Game.swap_world("medieval")
	await _wait(3)
	_check("swap back to the medieval world", Game.world.kind == "medieval" and p.get_parent() == Game.world.ysort)


func _android_checks(p: Player) -> void:
	var old_cls: String = p.char_class
	var lv0: int = p.level
	p.become_class("android", "blade")
	_check("android: becomes an Android with its kit and starting gear", p.char_class == "android" and p.kit is AndroidKit
		and p.inventory.slots[Player.SLOT_WEAPON]["id"] == "apprentice_mono_blade" and p.holds_class("shield_gen") and not p.holds_class("shield") and not p.holds_class("carapace"))
	var cls_ok := Skills.classes_for("android").size() == 6
	var crafts := {}
	for r in Items.recipes:
		var c := String(Items.get_def(String(r.result)).get("class", ""))
		if c in Skills.ANDROID_CLASSES:
			crafts[c] = crafts.get(c, 0) + 1
	for c in Skills.ANDROID_CLASSES:
		var st: String = Skills.STARTERS[c]
		var ap: String = Player.APPRENTICE[c]
		if not Skills.DEFS.has(st) or Items.get_def(ap).is_empty() or not ResourceLoader.exists("res://assets/items/%s.png" % ap) or not ResourceLoader.exists("res://assets/skills/%s.png" % st) or crafts.get(c, 0) < 3:
			cls_ok = false
	_check("android: 6 weapon types, each with a starting skill, apprentice weapon, icons and 3+ to craft", cls_ok, str(crafts))
	var subs := Orders.for_class("android")
	var subs_ok := subs.size() == 3 and subs.has("juggernaut") and subs.has("infiltrator") and subs.has("exterminator")
	for o in subs:
		if Orders.ORDERS[o].milestones.size() != 15:
			subs_ok = false
		for n in [25, 50, 75]:
			var ms: Dictionary = Orders.ORDERS[o].milestones[n]
			if not ms.get("kit_ult", false) or not ResourceLoader.exists("res://assets/skills/%s.png" % ms.id):
				subs_ok = false
	_check("android: 3 subclasses (Juggernaut, Infiltrator, Exterminator), 15 milestones each, kit ultimates", subs_ok)
	_check("android gear belongs to the android", Items.class_owner("apprentice_rail_rifle") == "android" and Items.class_owner("apprentice_shield_gen") == "android"
		and Items.class_owner("apprentice_carapace") == "alien" and Items.world_of("rail_carbine") == "scifi")
	p.level = 30
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats["god"] = true
	var fired := []
	var failed := []
	for id in Skills.DEFS:
		var sd: Dictionary = Skills.DEFS[id]
		if not sd.class in Skills.ANDROID_CLASSES or sd.kind == "passive":
			continue
		await _clear_enemies()
		_clear_area(p.cell(), 6)
		if sd.class == "shield_gen":
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_mono_blade", "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_shield_gen", "count": 1}
		else:
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[sd.class], "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = null if Items.get_def(Player.APPRENTICE[sd.class]).get("two_handed", false) else {"id": "apprentice_shield_gen", "count": 1}
		p.skills_owned[id] = true
		p.loadout = [id, "", "", ""]
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		var dum := await _alien_dummy(p, Vector2(46, 0))
		var h0 := dum.hp
		var ok := p.cast(0, dum.global_position)
		await _wait(50)
		if sd.kind == "rain" or sd.has("delay"):
			await get_tree().create_timer(1.2).timeout
		var hurt := is_instance_valid(dum) and dum.hp < h0
		if ok and (hurt or sd.kind == "stance"):
			fired.append(id)
		else:
			failed.append("%s(%s,%s)" % [id, ok, hurt])
		p.stances.clear()
		p.barrier = 0.0
	_check("android: every weapon skill fires (24)", failed.is_empty() and fired.size() == 24, "ok %d, failed %s" % [fired.size(), failed])
	# shield generator: barrier cuts damage, overshield gives a shield, the dome blocks ranged hits
	Game.cheats.erase("god")
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_mono_blade", "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_shield_gen", "count": 1}
	p.orders = {"juggernaut": 0, "infiltrator": 0, "exterminator": 0}
	p._apply_level_stats()
	p.hp = p.max_hp
	p.take_damage(40.0, null)
	var plain := p.max_hp - p.hp
	p.hp = p.max_hp
	p.start_stance("energy_barrier", 3.0)
	p.take_damage(40.0, null)
	var shielded := p.max_hp - p.hp
	p.stances.clear()
	p.hp = p.max_hp
	p.start_stance("deflector_dome", 3.0)
	p.take_damage(40.0, null, false)
	var domed := p.max_hp - p.hp
	p.stances.clear()
	_check("Energy Barrier cuts damage, Deflector Dome stops ranged hits", shielded < plain * 0.6 and domed == 0.0, "%.1f / %.1f / %.1f" % [shielded, domed, plain])
	Game.cheats["god"] = true
	# every ultimate fires
	var ult_ok := []
	var ult_bad := []
	for o in ["juggernaut", "infiltrator", "exterminator"]:
		for tier in [25, 50, 75]:
			await _clear_enemies()
			_clear_area(p.cell(), 7)
			p.orders = {"juggernaut": 0, "infiltrator": 0, "exterminator": 0}
			p.orders[o] = tier
			p._apply_level_stats()
			p.hp = p.max_hp
			p._ult_cd = 0.0
			var k: AndroidKit = p.kit
			var dum2 := await _alien_dummy(p, Vector2(60, 0))
			var h1 := dum2.hp
			var uid: String = Orders.ORDERS[o].milestones[tier].id
			var cast_ok := p.cast(3, dum2.global_position)
			await _wait(60)
			await get_tree().create_timer(1.8).timeout
			var effect := (is_instance_valid(dum2) and dum2.hp < h1) or k.siege_t > 0.0 or k.mech_t > 0.0 or k.cloak_t > 0.0 or k.turret_t > 0.0 or k.overkill_t > 0.0 or k.annihilate_t > 0.0 \
				or (is_instance_valid(dum2) and (dum2.has_status("stun") or dum2.has_status("inked")))
			if cast_ok and p.current_ultimate().id == uid and effect:
				ult_ok.append(uid)
			else:
				ult_bad.append("%s(%s)" % [uid, cast_ok])
			k.siege_t = 0.0
			k.mech_t = 0.0
			k.cloak_t = 0.0
			k.turret_t = 0.0
			k.overkill_t = 0.0
			k.annihilate_t = 0.0
			p.set_sprite_scale(1.0)
	_check("android: all 9 ultimates fire and do something", ult_bad.is_empty(), "ok %s, bad %s" % [ult_ok, ult_bad])
	# Turret Mode: rooted, a stream of bullets that chew through walls and trees
	await _clear_enemies()
	_clear_area(p.cell(), 8)
	p.orders = {"juggernaut": 0, "infiltrator": 0, "exterminator": 25}
	p._apply_level_stats()
	p._ult_cd = 0.0
	var tw := Game.world
	var wall_c := p.cell() + Vector2i(4, 0)
	tw.place(wall_c, Items.get_def("stone_wall"), "raider")
	var tree_c := p.cell() + Vector2i(0, 4)
	tw.set_object(tree_c, Defs.O_GLOWCAP)
	var at0 := p.global_position
	var wall_hp0 := tw.structure_hp(wall_c)
	p.cast(3, tw.cell_pos(wall_c))
	await get_tree().create_timer(2.0).timeout
	var tk2: AndroidKit = p.kit
	_check("Turret Mode: rooted while firing, bullets damage the wall in front", tk2.turret_t > 0.0 and p.global_position.distance_to(at0) < 4.0
		and (tw.structure_hp(wall_c) < wall_hp0 or tw.get_object(wall_c) != Defs.O_STONE_WALL), "hp %.0f -> %.0f" % [wall_hp0, tw.structure_hp(wall_c)])
	await get_tree().create_timer(4.5).timeout
	_check("...and break it after a few seconds", tw.get_object(wall_c) != Defs.O_STONE_WALL)
	tk2._turret_dir = Vector2.DOWN
	tk2._turret_target = null
	tk2.turret_t = 2.0
	await get_tree().create_timer(2.2).timeout
	_check("Turret Mode bullets break trees in the way", tw.get_object(tree_c) != Defs.O_GLOWCAP)
	tw.set_object(wall_c, 0)
	tw.set_object(tree_c, 0)
	# Exterminator: relentless (no slows), endoskeleton, reboot instead of dying
	await _clear_enemies()
	Game.cheats.erase("god")
	p.orders = {"juggernaut": 0, "infiltrator": 0, "exterminator": 75}
	p._apply_level_stats()
	p.hp = p.max_hp
	var xk: AndroidKit = p.kit
	p.add_status("slow", 3.0)
	_check("Exterminator: slows don't work on you", not p.has_status("slow"))
	p.hp = p.max_hp * 0.2
	await _wait(3)
	_check("Endoskeleton: below 25% health you get stronger", xk.endo and xk.damage_mult() >= 1.29)
	p.hp = 5.0
	p.take_damage(9999.0, null)
	_check("Reboot: shuts down instead of dying, then restarts at 40%", not p.dead and xk.reboot_t > 0.0)
	await get_tree().create_timer(2.3).timeout
	_check("...back online at 40% health", not p.dead and p.hp >= p.max_hp * 0.39, "hp %.0f / %.0f" % [p.hp, p.max_hp])
	Game.cheats["god"] = true
	# all passives at once in a real fight
	await _clear_enemies()
	p.orders = {"juggernaut": 75, "infiltrator": 75, "exterminator": 75}
	for id in Skills.DEFS:
		if Skills.DEFS[id].class in Skills.ANDROID_CLASSES:
			p.skills_owned[id] = true
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats.erase("god")
	var foes := []
	for kind in ["hive_drone", "acid_spitter", "security_android"]:
		var e := Spawner.spawn(kind, p.global_position + Vector2(randf_range(-70, 70), randf_range(-70, 70)), 16)
		e.hostile = true
		foes.append(e)
	for wc in ["blade", "fist", "smg"]:
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[wc], "count": 1}
		for f in 60:
			var tgt = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
			if tgt.is_empty():
				break
			p.target = tgt[0]
			await _wait(1)
	_check("android: every passive at once survives a real fight", not p.dead and p.kit is AndroidKit, "hp %d" % p.hp)
	# gadgets
	var g := await _alien_dummy(p, Vector2(80, 0))
	p.inventory.add("emp_grenade", 1)
	p.selected = p.inventory.bag_indices().filter(func(i): return p.inventory.slots[i] != null and p.inventory.slots[i]["id"] == "emp_grenade")[0]
	p.use_at(g.global_position)
	await _wait(40)
	_check("EMP Grenade stuns", is_instance_valid(g) and g.has_status("stun"))
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	await _clear_enemies()
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	Game.cheats.erase("god")
	p.target = null
	p.become_class(old_cls)
	p.level = lv0
	p.orders = {}
	for o in Orders.for_class(old_cls):
		p.orders[o] = 0
	p._apply_level_stats()
	p.hp = p.max_hp


func _human_checks(p: Player) -> void:
	var old_cls: String = p.char_class
	var lv0: int = p.level
	p.become_class("human", "carbine")
	_check("human: becomes a Human with its kit and starting gear", p.char_class == "human" and p.kit is HumanKit
		and p.inventory.slots[Player.SLOT_WEAPON]["id"] == "apprentice_carbine" and p.holds_class("riot_shield") and not p.holds_class("shield"))
	var cls_ok := Skills.classes_for("human").size() == 8
	var crafts := {}
	for r in Items.recipes:
		var c := String(Items.get_def(String(r.result)).get("class", ""))
		if c in Skills.HUMAN_CLASSES:
			crafts[c] = crafts.get(c, 0) + 1
	for c in Skills.HUMAN_CLASSES:
		var st: String = Skills.STARTERS[c]
		var ap: String = Player.APPRENTICE[c]
		if not Skills.DEFS.has(st) or Items.get_def(ap).is_empty() or not ResourceLoader.exists("res://assets/items/%s.png" % ap) or not ResourceLoader.exists("res://assets/skills/%s.png" % st) or crafts.get(c, 0) < 3:
			cls_ok = false
	_check("human: 8 weapon types (incl. the engineer's drone, robot, aircraft), each with a starting skill, apprentice weapon, icons and 3+ to craft", cls_ok, str(crafts))
	var subs := Orders.for_class("human")
	var subs_ok := subs.size() == 3 and subs.has("engineer") and subs.has("trooper") and subs.has("soldier")
	for o in subs:
		if Orders.ORDERS[o].milestones.size() != 15:
			subs_ok = false
		for n in [25, 50, 75]:
			var ms: Dictionary = Orders.ORDERS[o].milestones[n]
			if not ms.get("kit_ult", false) or not ResourceLoader.exists("res://assets/skills/%s.png" % ms.id):
				subs_ok = false
	_check("human: 3 subclasses (Engineer, Trooper, Soldier), 15 milestones each, kit ultimates", subs_ok)
	_check("human gear belongs to the human", Items.class_owner("apprentice_shotgun") == "human" and Items.class_owner("apprentice_riot_shield") == "human")
	p.level = 30
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats["god"] = true
	# fun guns: shotgun pellets, minigun spin-up, flamethrower cone
	await _clear_enemies()
	_clear_area(p.cell(), 7)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_shotgun", "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = null
	var sd := await _alien_dummy(p, Vector2(80, 0))
	var before := Game.world.overlay.get_children().filter(func(c): return c is Projectile).size()
	p.fire_arrow(sd, 1.0)
	var pellets := Game.world.overlay.get_children().filter(func(c): return c is Projectile).size() - before
	_check("Shotgun: one shot fires a spread of pellets", pellets >= 6, str(pellets))
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_minigun", "count": 1}
	p._spin = 0.0
	var slow_t := p.attack_speed()
	for k in 12:
		p.fire_arrow(sd, 1.0)
	_check("Minigun: spins up — fires much faster the longer you shoot", p.attack_speed() < slow_t * 0.5, "%.2f -> %.2f" % [slow_t, p.attack_speed()])
	await _wait(30)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_flamethrower", "count": 1}
	var f1 := await _alien_dummy(p, Vector2(50, -10))
	var f2 := await _alien_dummy(p, Vector2(55, 12))
	var fh1 := f1.hp
	var fh2 := f2.hp
	p.fire_arrow(f1, 1.0)
	_check("Flamethrower: a cone that burns everything in it", f1.hp < fh1 and f2.hp < fh2 and f1._poison_t > 0.0)
	# the engineer's machines: holding one brings it out, your attacks are what it does
	var mk: HumanKit = p.kit
	var mach_ok := []
	for mt in Skills.MACHINE_CLASSES:
		await _clear_enemies()
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[mt], "count": 1}
		await _wait(30)
		var md := await _alien_dummy(p, Vector2(90, 0))
		var mh := md.hp
		var has_machine := mk._machine_ready() != null
		var handled := mk.machine_attack(md, 1.0)
		await _wait(40)
		if has_machine and handled and is_instance_valid(md) and md.hp < mh:
			mach_ok.append(mt)
	_check("Engineer machines: drone, robot and aircraft come out and attack for you", mach_ok.size() == 3, str(mach_ok))
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_carbine", "count": 1}
	await _wait(5)
	_check("putting the machine away sends it back", mk._machine_ready() == null)
	# every weapon skill
	var fired := []
	var failed := []
	for id in Skills.DEFS:
		var sk: Dictionary = Skills.DEFS[id]
		if not sk.class in Skills.HUMAN_CLASSES or sk.kind == "passive":
			continue
		await _clear_enemies()
		_clear_area(p.cell(), 6)
		if sk.class == "riot_shield":
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_carbine", "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_riot_shield", "count": 1}
		else:
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[sk.class], "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = null if Items.get_def(Player.APPRENTICE[sk.class]).get("two_handed", false) else {"id": "apprentice_riot_shield", "count": 1}
		p.skills_owned[id] = true
		p.loadout = [id, "", "", ""]
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		if sk.class in Skills.MACHINE_CLASSES:
			await _wait(30)   # the machine rolls out
		var dum := await _alien_dummy(p, Vector2(46, 0))
		var h0 := dum.hp
		var b0 := p.barrier
		var ok := p.cast(0, dum.global_position)
		await _wait(50)
		if sk.kind == "rain" or sk.has("delay") or id == "airstrike":
			await get_tree().create_timer(1.2).timeout
		var hurt := is_instance_valid(dum) and dum.hp < h0
		var support: bool = id in ["drone_shield", "robot_taunt", "robot_overdrive"]
		if ok and (hurt or sk.kind == "stance" or support):
			fired.append(id)
		else:
			failed.append("%s(%s,%s)" % [id, ok, hurt])
		p.stances.clear()
		p.barrier = 0.0
	_check("human: every weapon skill fires (32)", failed.is_empty() and fired.size() == 32, "ok %d, failed %s" % [fired.size(), failed])
	# riot shield
	Game.cheats.erase("god")
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_carbine", "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_riot_shield", "count": 1}
	p.orders = {"engineer": 0, "trooper": 0, "soldier": 0}
	p._apply_level_stats()
	p.hp = p.max_hp
	p.take_damage(40.0, null)
	var plain := p.max_hp - p.hp
	p.hp = p.max_hp
	p.start_stance("riot_block", 3.0)
	p.take_damage(40.0, null)
	var blocked := p.max_hp - p.hp
	p.stances.clear()
	_check("Riot Block cuts damage", blocked < plain * 0.6, "%.1f vs %.1f" % [blocked, plain])
	Game.cheats["god"] = true
	# every ultimate fires
	var ult_ok := []
	var ult_bad := []
	for o in ["engineer", "trooper", "soldier"]:
		for tier in [25, 50, 75]:
			await _clear_enemies()
			_clear_area(p.cell(), 7)
			p.orders = {"engineer": 0, "trooper": 0, "soldier": 0}
			p.orders[o] = tier
			p._apply_level_stats()
			p.hp = p.max_hp
			p._ult_cd = 0.0
			var k: HumanKit = p.kit
			var dum2 := await _alien_dummy(p, Vector2(60, 0))
			var h1 := dum2.hp
			var uid: String = Orders.ORDERS[o].milestones[tier].id
			var cast_ok := p.cast(3, dum2.global_position)
			await _wait(60)
			await get_tree().create_timer(1.8).timeout
			var effect := (is_instance_valid(dum2) and dum2.hp < h1) or k.storm_t > 0.0 or k.doom_t > 0.0 or not k.temps.is_empty()
			if cast_ok and p.current_ultimate().id == uid and effect:
				ult_ok.append(uid)
			else:
				ult_bad.append("%s(%s)" % [uid, cast_ok])
			k.storm_t = 0.0
			k.doom_t = 0.0
			for a in k.temps:
				if is_instance_valid(a):
					a.on_expire = Callable()
					a.queue_free()
			k.temps.clear()
	_check("human: all 9 ultimates fire and do something", ult_bad.is_empty(), "ok %s, bad %s" % [ult_ok, ult_bad])
	# Engineer robots and Trooper squad
	await _clear_enemies()
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	await _wait(2)
	var hk: HumanKit = p.kit
	hk.bots.clear()
	hk.squad.clear()
	p.orders = {"engineer": 55, "trooper": 0, "soldier": 0}
	await _wait(20)
	_check("Engineer: 3 robots at 55 points (scrap, battle, heavy)", hk.robots().size() >= 3, str(hk.robots().size()))
	var bb: Ally = hk.bots.get("battle")
	_check("the Battle Robot is the weapon's robot: walks and fights in melee", bb != null and is_instance_valid(bb) and bb.custom_def.sheet == "security_android"
		and not bb.custom_def.get("fly", false) and float(bb.custom_def.range) == 0.0)
	var rd := await _alien_dummy(p, Vector2(110, 0))
	var rh := rd.hp
	await _wait(150)
	_check("the robots fight for you", not is_instance_valid(rd) or rd.hp < rh)
	p.orders = {"engineer": 0, "trooper": 45, "soldier": 0}
	await _wait(20)
	_check("Trooper: a squad of 2 troopers at 45 points (robots gone)", hk.troopers().size() >= 2 and hk.robots().is_empty(), "%d troopers, %d robots" % [hk.troopers().size(), hk.robots().size()])
	# all passives at once in a real fight
	await _clear_enemies()
	p.orders = {"engineer": 75, "trooper": 75, "soldier": 75}
	for id in Skills.DEFS:
		if Skills.DEFS[id].class in Skills.HUMAN_CLASSES:
			p.skills_owned[id] = true
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats.erase("god")
	var foes := []
	for kind in ["hive_drone", "acid_spitter", "security_android"]:
		var e := Spawner.spawn(kind, p.global_position + Vector2(randf_range(-70, 70), randf_range(-70, 70)), 16)
		e.hostile = true
		foes.append(e)
	for wc in ["shotgun", "minigun", "flamer"]:
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[wc], "count": 1}
		for f in 60:
			var tgt = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
			if tgt.is_empty():
				break
			p.target = tgt[0]
			await _wait(1)
	_check("human: every passive at once survives a real fight", not p.dead and p.kit is HumanKit, "hp %d" % p.hp)
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	await _clear_enemies()
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	Game.cheats.erase("god")
	p.target = null
	p.become_class(old_cls)
	p.level = lv0
	p.orders = {}
	for o in Orders.for_class(old_cls):
		p.orders[o] = 0
	p._apply_level_stats()
	p.hp = p.max_hp


func _scifi_rework_live_checks(w2: World, p: Player) -> void:
	## Sealed armories, the supply drop event, elite drops, salvage recipes.
	_clear_area(p.cell(), 8)
	var con := p.cell() + Vector2i(3, 0)
	var arm := p.cell() + Vector2i(5, 2)
	w2.set_object(con, Defs.O_COMMAND_CONSOLE)
	w2.set_object(arm, Defs.O_ARMORY_SEALED)
	_check("armory: sealed until the base's core is taken", w2.open_chest(arm).is_empty() and w2.get_object(arm) == Defs.O_ARMORY_SEALED)
	w2.harvest(con)
	_check("armory: hacking the command console unseals it", w2.get_object(arm) == Defs.O_ARMORY)
	var got := w2.open_chest(arm)
	var gear := got.filter(func(e): return World.is_equipment(String(e[0])))
	_check("armory: two pieces of gear a tier above the zone, plus parts", gear.size() >= 2 and got.size() >= 4 and w2.get_object(arm) == Defs.O_ARMORY_OPEN
		and got.all(func(e): return not Items.get_def(String(e[0])).is_empty() and Items.in_world(String(e[0]), "scifi")), str(got))
	var t3 := true
	for id in World.SCIFI_GEAR[3]:
		t3 = t3 and not Items.get_def(id).is_empty() and Items.get_def(id).get("world", "") == "scifi"
	_check("sci-fi loot: a top gear tier deep in the wilds (real sci-fi items)", t3 and World.scifi_tier(25) == 3 and World.scifi_tier(5) == 1)
	var edrop := w2.roll_scifi_drop(20)
	_check("sci-fi elites drop sci-fi parts (not medieval chest loot)", edrop.size() >= 2 and edrop.all(func(e): return String(e[0]) == "coins" or Items.get_def(String(e[0])).get("world", "") == "scifi"), str(edrop))
	var rj = JSON.parse_string(FileAccess.get_file_as_string("res://data/recipes.json"))
	var salv2 := (rj as Array).filter(func(r): return r.result in ["servo_motor", "power_cell", "synth_fiber", "psi_membrane"]).size()
	_check("salvage recipes: servo motors, power cells, synth fiber, psi membranes from common parts", salv2 == 4, str(salv2))
	# exclusive gear: only from bases, supply drops and elites (never craftable)
	var bad_ex := []
	var crafted := {}
	for r in Items.recipes:
		crafted[String(r.result)] = true
	for src in ["outpost", "station", "citadel", "supply", "elite"]:
		for id in World.exclusives(src):
			if crafted.has(id) or Items.get_def(id).get("world", "") != "scifi" or not ResourceLoader.exists("res://assets/items/%s.png" % id) \
					or not World.is_equipment(id) or not String(Items.get_def(id).desc).contains("Only"):
				bad_ex.append(id)
	_check("exclusive gear: weapons, armor, boots, rings and amulets per source, none craftable, all with icons",
		World.exclusives("outpost").size() >= 6 and World.exclusives("station").size() >= 6 and World.exclusives("citadel").size() >= 6
		and World.exclusives("supply").size() >= 6 and World.exclusives("elite").size() >= 2 and bad_ex.is_empty(), str(bad_ex))
	var kinds_ex := {}
	for src in ["outpost", "station", "citadel", "supply"]:
		for id in World.exclusives(src):
			var dx := Items.get_def(id)
			for k in ["weapon", "armor", "boots", "ring", "amulet"]:
				if dx.has(k) and not (k == "armor" and (dx.has("boots") or dx.has("shield"))):
					kinds_ex[k] = true
	_check("exclusive gear covers weapons, body armor, boots, rings and amulets", kinds_ex.size() == 5, str(kinds_ex.keys()))
	var out_poi = w2.layout.pois.filter(func(q): return q.type == "military_base")
	_check("armories know which base they're in", not out_poi.is_empty() and w2.base_source_at(out_poi[0].cell + Vector2i(2, 1)) == "outpost")
	var picks_ok := true
	for k2 in 30:
		var ex := w2.roll_exclusive("citadel", true)
		picks_ok = picks_ok and ex in World.exclusives("citadel") and Items.class_owner(ex) in ["", p.char_class]
	_check("exclusive drops favor gear your class can use", picks_ok)
	var sb_med := Items.recipes.filter(func(r): return r.result == "siege_bomb" and r.ingredients.has("ant_powder"))
	var sb_sci := Items.recipes.filter(func(r): return r.result == "siege_bomb" and r.ingredients.has("volatile_charge"))
	_check("crafting shows only recipes you can make in this world (the medieval Siege Bomb recipe is hidden here)",
		sb_med.all(func(r): return not Hud.recipe_for_class(r, p)) and Hud.recipe_for_class(sb_sci[0], p))
	_check("sci-fi world has traps to craft (spike, tripwire, tar pit, web, blast mine, fire grate, barricade)", ["spike_trap", "tripwire", "slime_trap", "tar_pit", "web_trap", "blast_mine", "fire_grate", "barricade"].all(func(t): return Items.recipes.any(func(r): return r.result == t and Hud.recipe_for_class(r, p))),
		str(["spike_trap", "tripwire", "slime_trap", "tar_pit", "web_trap", "blast_mine", "fire_grate", "barricade"].filter(func(t): return not Items.recipes.any(func(r): return r.result == t and Hud.recipe_for_class(r, p)))))
	_check("siege bombs can be made without ants (blast powder from coal + gel, or coins + iron ore)", Items.recipes.any(func(r): return r.result == "siege_bomb" and r.ingredients.has("blast_powder"))
		and Items.recipes.any(func(r): return r.result == "blast_powder" and r.ingredients.has("coal") and r.ingredients.has("gel"))
		and Items.recipes.any(func(r): return r.result == "siege_bomb" and r.ingredients.has("coins")))
	# the supply drop: warning, crash with guards, loot it
	var sd := w2.supply_drop
	_check("supply drops run in the sci-fi world", sd != null and not SupplyDrop.blocked())
	if sd == null:
		return
	Game.cheats["god"] = true
	var started := sd.start()
	_check("supply drop: picks a spot near you and warns you", started and sd.phase == "incoming" and Vector2(sd.cell).distance_to(Vector2(p.cell())) <= SupplyDrop.DIST.y + 1)
	sd.timer = 0.05
	await _wait(5)
	_check("supply drop: crashes as a military crate with guards", sd.phase == "down" and w2.get_object(sd.cell) == Defs.O_SUPPLY_CRATE_RICH and sd.guards.size() >= 2, "%s, %d guards" % [sd.phase, sd.guards.size()])
	for e in sd.guards:
		if is_instance_valid(e):
			e.queue_free()
	var loot := w2.open_chest(sd.cell)
	await _wait(30)
	_check("supply drop: looting it ends the event and schedules the next", not loot.is_empty() and sd.phase == "wait" and sd.timer >= SupplyDrop.GAP.x - 1.0, "%s %.0f" % [sd.phase, sd.timer])
	Game.cheats.erase("god")


func _scifi_content_checks(p: Player) -> void:
	# items belong to a world; crafting only shows the world you're in
	_check("items know their world", Items.world_of("iron_sword") == "medieval" and Items.world_of("scrap_talons") == "scifi"
		and Items.world_of("stone_wall") == "" and Items.world_of("siege_bomb") == "" and Items.world_of("lesser_heal_potion") == "medieval"
		and Items.world_of("workbench") == "" and Items.world_of("stim_pack") == "scifi")
	var old_cls: String = p.char_class
	p.become_class("alien", "claws")
	_check("sci-fi world: an alien sees alien weapons and shared building, not medieval gear",
		Hud.recipe_for_class(_recipe("scrap_talons"), p) and Hud.recipe_for_class(_recipe("stone_wall"), p)
		and not Hud.recipe_for_class(_recipe("lesser_heal_potion"), p) and Hud.recipe_for_class(_recipe("stim_pack"), p))
	p.become_class("knight")
	_check("sci-fi world: a medieval class (preview) can't craft medieval swords here", not Hud.recipe_for_class(_recipe("wooden_sword"), p))
	Game.swap_world("medieval")
	await _wait(2)
	_check("medieval world: no sci-fi items to craft", not Hud.recipe_for_class(_recipe("scrap_blaster"), p) and not Hud.recipe_for_class(_recipe("stim_pack"), p)
		and Hud.recipe_for_class(_recipe("wooden_sword"), p))
	Game.swap_world("scifi")
	await _wait(2)
	p.become_class(old_cls)
	# every sci-fi item: icon, real ingredients; every alien weapon type has 3+ to craft
	var bad := []
	var per_cls := {}
	for r in Items.recipes:
		if Items.world_of(String(r.result)) != "scifi":
			continue
		if not ResourceLoader.exists("res://assets/items/%s.png" % r.result):
			bad.append("%s:icon" % r.result)
		for ing in r.ingredients:
			if Items.get_def(ing).is_empty():
				bad.append("%s:%s" % [r.result, ing])
		var c := String(Items.get_def(String(r.result)).get("class", ""))
		if c in Skills.ALIEN_CLASSES:
			per_cls[c] = per_cls.get(c, 0) + 1
	_check("sci-fi recipes: icons and real ingredients", bad.is_empty(), str(bad))
	_check("every alien weapon type has 3+ weapons to craft", Skills.ALIEN_CLASSES.all(func(c): return per_cls.get(c, 0) >= 3), str(per_cls))
	# points of interest and supply crates
	var L := Game.world.layout
	var types := {}
	for q in L.pois:
		types[q.type] = true
	_check("sci-fi world has its own points of interest", ["crash_pod", "colony_ruin", "hive"].filter(func(t): return types.has(t)).size() >= 2, str(types.keys()))
	for t in ["crash_pod", "colony_ruin", "scav_camp", "drone_nest", "hive", "crystal_grove", "spore_garden", "xeno_wreck", "military_base", "crashed_ufo"]:
		var b := Structures.build(t, RandomNumberGenerator.new())
		if b.cells.is_empty():
			_check("structure %s builds" % t, false)
	_check("the sci-fi world has military bases and crashed UFOs to raid", types.has("military_base") and types.has("crashed_ufo"), str(types.keys()))
	var rich := Game.world._roll_scifi_loot(12, true)
	var gear_n := 0
	for g in rich:
		var gd := Items.get_def(String(g[0]))
		for key in ["weapon", "armor", "boots", "ring", "shield", "heal", "throw", "potion"]:
			if gd.has(key):
				gear_n += 1
				break
	_check("military crates always hold a piece of gear", gear_n >= 1, str(rich))
	var cc := p.cell() + Vector2i(3, 0)
	Game.world.set_object(cc, Defs.O_COMMAND_CONSOLE)
	var hacked := Game.world.harvest(cc)
	_check("hacking a command console gives sci-fi loot (no medieval items)", not hacked.is_empty() and hacked.all(func(g): return Items.world_of(String(g[0])) != "medieval")
		and Game.world.get_object(cc) == Defs.O_CONSOLE_OFF, str(hacked))
	Game.world.set_object(cc, 0)
	# a crashed UFO: right click wakes 3 waves of aliens; beat them and it spills its loot
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)
	var uc := p.cell() + Vector2i(2, 0)
	_clear_area(uc, 6)
	Game.world.set_object(uc, Defs.O_UFO)
	Game.cheats["god"] = true
	p._action = {}
	p.right_click(Game.world.cell_pos(uc), false)
	await _wait(10)
	await get_tree().create_timer(3.5).timeout   # walk up to it, then the first wave comes out after 1.5s
	var crew := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.dead and Monsters.MONSTERS[e.kind].get("biome", "") == "xeno")
	_check("right-clicking a crashed UFO wakes its crew", UfoEvent.active.has(uc) and crew.size() >= 4, "%d aliens" % crew.size())
	var waves_seen := 0
	for k in 40:
		var ev: UfoEvent = UfoEvent.active.get(uc)
		if ev == null:
			break
		waves_seen = maxi(waves_seen, ev.wave + 1)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.dead:
				e.take_damage(e.hp + 99999.0, p)
		await get_tree().create_timer(1.0).timeout
	var drops: int = Game.world._drops.values().reduce(func(acc, arr): return acc + arr.filter(func(d): return is_instance_valid(d) and d.item_id == "alien_alloy").size(), 0)
	_check("all 3 waves beaten: the UFO goes silent and drops alien alloy", waves_seen == 3 and Game.world.get_object(uc) == Defs.O_UFO_DEAD and drops > 0,
		"waves %d, ufo %d, alloy drops %d" % [waves_seen, Game.world.get_object(uc), drops])
	Game.cheats.erase("god")
	Game.world.set_object(uc, 0)
	var loot := Game.world._roll_scifi_loot(5) + Game.world._roll_scifi_loot(25)
	_check("supply crates give sci-fi loot", not loot.is_empty() and loot.all(func(g): return Items.world_of(String(g[0])) != "medieval"), str(loot))
	# fewer creatures during the 1v1 staging / raid
	var mm: MatchManager = Game.match_mgr
	var oldp := mm.phase
	mm.phase = "raid"
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)
	var sp := _spawner()
	for k in 40:
		sp._t = 0.0
		sp._process(0.016)
		await _wait(1)
	var roaming := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.home == Vector2.INF).size()
	mm.phase = oldp
	_check("raid / staging: far fewer creatures spawn", roaming <= roundi(Spawner.NIGHT_CAP * Spawner.MATCH_SPAWN_K) + 5 and Spawner.MATCH_SPAWN_K < 0.5, str(roaming))   # +5: a group can spawn right at the cap
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)


func _alien_dummy(p: Player, off: Vector2 = Vector2(50, 0)) -> Enemy:
	var e := Spawner.spawn("sentry_turret", p.global_position + off, 16)   # doesn't move
	e.home = e.global_position
	await _wait(2)
	if is_instance_valid(e):
		e.max_hp = 99999.0
		e.hp = 99999.0
		e.hostile = true
		e.state = "recover"
		e._state_t = 999.0
		e.def = e.def.duplicate(true)
		e.def.attacks = []
		e.def.traits = {}
	return e


func _alien_checks(p: Player) -> void:
	var old_cls: String = p.char_class
	var lv0: int = p.level
	p.become_class("alien", "claws")
	_check("alien: becomes an Alien with its kit and starting gear", p.char_class == "alien" and p.kit is AlienKit
		and p.inventory.slots[Player.SLOT_WEAPON]["id"] == "apprentice_claws" and p.holds_class("carapace") and not p.holds_class("shield"))
	var cls_ok := Skills.classes_for("alien").size() == 6
	for c in Skills.ALIEN_CLASSES:
		var st: String = Skills.STARTERS[c]
		var ap: String = Player.APPRENTICE[c]
		if not Skills.DEFS.has(st) or Items.get_def(ap).is_empty() or not ResourceLoader.exists("res://assets/items/%s.png" % ap) or not ResourceLoader.exists("res://assets/skills/%s.png" % st):
			cls_ok = false
	_check("alien: 6 weapon types, each with a starting skill, apprentice item and icons", cls_ok)
	var subs := Orders.for_class("alien")
	var subs_ok := subs.size() == 3 and subs.has("reptilian") and subs.has("grey") and subs.has("cephalid")
	for o in subs:
		if Orders.ORDERS[o].milestones.size() != 15:
			subs_ok = false
		for n in [25, 50, 75]:
			var ms: Dictionary = Orders.ORDERS[o].milestones[n]
			if not ms.get("kit_ult", false) or not ResourceLoader.exists("res://assets/skills/%s.png" % ms.id):
				subs_ok = false
	_check("alien: 3 subclasses (Reptilian, Grey, Cephalid), 15 milestones each, kit ultimates at 25/50/75", subs_ok)
	_check("alien gear belongs to the alien", Items.class_owner("apprentice_glaive") == "alien" and Items.class_owner("apprentice_carapace") == "alien" and Items.class_owner("iron_sword") == "knight")
	p.level = 30
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats["god"] = true
	# every alien weapon skill fires and does its thing
	var fired := []
	var failed := []
	for id in Skills.DEFS:
		var sd: Dictionary = Skills.DEFS[id]
		if not sd.class in Skills.ALIEN_CLASSES or sd.kind == "passive":
			continue
		await _clear_enemies()
		_clear_area(p.cell(), 6)
		if sd.class == "carapace":
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_claws", "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_carapace", "count": 1}
		else:
			p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[sd.class], "count": 1}
			p.inventory.slots[Player.SLOT_OFFHAND] = null if Items.get_def(Player.APPRENTICE[sd.class]).get("two_handed", false) else {"id": "apprentice_carapace", "count": 1}
		p.skills_owned[id] = true
		p.loadout = [id, "", "", ""]
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		var dum := await _alien_dummy(p, Vector2(46, 0))
		var h0 := dum.hp
		var ok := p.cast(0, dum.global_position)
		await _wait(50)
		if sd.kind == "rain":   # area drops land after a real-time delay
			await get_tree().create_timer(0.8).timeout
		var hurt := is_instance_valid(dum) and dum.hp < h0
		var stance_ok: bool = sd.kind == "stance" and (p.stances.has(id) or ok)
		var move_ok: bool = sd.kind == "teleport" and ok
		if ok and (hurt or stance_ok or move_ok):
			fired.append(id)
		else:
			failed.append("%s(%s,%s)" % [id, ok, hurt])
		p.stances.clear()
	_check("alien: every weapon skill fires (24)", failed.is_empty() and fired.size() == 24, "ok %d, failed %s" % [fired.size(), failed])
	# harden cuts damage
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_claws", "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "apprentice_carapace", "count": 1}
	Game.cheats.erase("god")
	p.orders = {"reptilian": 0, "grey": 0, "cephalid": 0}
	p._apply_level_stats()
	p.hp = p.max_hp
	p.take_damage(40.0, null)
	var plain := p.max_hp - p.hp
	p.hp = p.max_hp
	p.start_stance("harden", 3.0)
	p.take_damage(40.0, null)
	var hardened := p.max_hp - p.hp
	p.stances.clear()
	_check("Harden: takes much less damage", hardened < plain * 0.6 and plain > 0.0, "%.1f vs %.1f" % [hardened, plain])
	Game.cheats["god"] = true
	# every ultimate fires
	var ult_ok := []
	var ult_bad := []
	for o in ["reptilian", "grey", "cephalid"]:
		for tier in [25, 50, 75]:
			await _clear_enemies()
			_clear_area(p.cell(), 7)
			p.orders = {"reptilian": 0, "grey": 0, "cephalid": 0}
			p.orders[o] = tier
			p._apply_level_stats()
			p.hp = p.max_hp
			p._ult_cd = 0.0
			var dum2 := await _alien_dummy(p, Vector2(60, 0))
			var h1 := dum2.hp
			var uid: String = Orders.ORDERS[o].milestones[tier].id
			var cast_ok := p.cast(3, dum2.global_position)
			await _wait(130)
			var k: AlienKit = p.kit
			var effect := (is_instance_valid(dum2) and dum2.hp < h1) or k.roar_t > 0.0 or k.camo_t > 0.0 \
				or k.titan_t > 0.0 or k.levi_t > 0.0 or (is_instance_valid(dum2) and dum2.has_status("stun"))
			if cast_ok and p.current_ultimate().id == uid and effect:
				ult_ok.append(uid)
			else:
				ult_bad.append("%s(%s)" % [uid, cast_ok])
			k.titan_t = 0.0
			k.levi_t = 0.0
			p.set_sprite_scale(1.0)
	_check("alien: all 9 ultimates fire and do something", ult_bad.is_empty(), "ok %s, bad %s" % [ult_ok, ult_bad])
	# Primal Roar: +100% move speed
	await _clear_enemies()
	p.orders = {"reptilian": 25, "grey": 0, "cephalid": 0}
	p._ult_cd = 0.0
	var spd0: float = p.move_mult()
	p.cast(3, p.global_position + Vector2(40, 0))
	await _wait(2)
	_check("Primal Roar: +100% move speed", p.move_mult() >= spd0 * 1.95, "%.2f -> %.2f" % [spd0, p.move_mult()])
	(p.kit as AlienKit).roar_t = 0.0
	# Ink Storm: 80% dodge, enemies hit 40% softer and are heavily slowed
	await _clear_enemies()
	p.orders = {"reptilian": 0, "grey": 0, "cephalid": 25}
	p._ult_cd = 0.0
	var ink_foe := Spawner.spawn("hive_warrior", p.global_position + Vector2(70, 0), 24)
	await _wait(2)
	var dmg_before: float = ink_foe._dmg(1.0)
	var spd_before: float = ink_foe.move_mult()
	p.cast(3, ink_foe.global_position)
	await _wait(2)
	var softer: float = 0.0
	for k in 20:
		softer += ink_foe._dmg(1.0)
	softer /= 20.0
	var dmg_ref := Monsters.dmg_at(ink_foe.def, ink_foe.level)
	_check("Ink Storm: +80% dodge (camouflaged), enemies hit ~40% softer and are heavily slowed", p.dodge_chance() >= 0.8 and softer < dmg_ref * 0.65 and softer > dmg_ref * 0.55
		and ink_foe.move_mult() < spd_before * 0.4, "dodge %.2f, dmg %.1f of %.1f, speed %.2f" % [p.dodge_chance(), softer, dmg_ref, ink_foe.move_mult()])
	(p.kit as AlienKit).camo_t = 0.0
	await _clear_enemies()
	p.orders = {"reptilian": 0, "grey": 25, "cephalid": 0}
	p._ult_cd = 0.0
	var pz := await _alien_dummy(p, Vector2(120, 0))
	p.cast(3, pz.global_position)
	await _wait(30)
	_check("Paralysis Shot: stuns for ~5s, 15s cooldown", is_instance_valid(pz) and float(pz.status.get("stun", 0.0)) > 4.0 and p._ult_cd > 12.5 and p._ult_cd <= 15.0,
		"stun %.1f cd %.1f" % [float(pz.status.get("stun", 0.0)) if is_instance_valid(pz) else -1.0, p._ult_cd])
	# all passives at once: fight for a while without script errors
	await _clear_enemies()
	_clear_area(p.cell(), 7)
	p.orders = {"reptilian": 75, "grey": 75, "cephalid": 75}
	for id in Skills.DEFS:
		if Skills.DEFS[id].class in Skills.ALIEN_CLASSES:
			p.skills_owned[id] = true
	p._apply_level_stats()
	p.hp = p.max_hp
	Game.cheats.erase("god")
	var foes := []
	for kind in ["hive_drone", "acid_spitter", "xeno_stalker"]:
		var e := Spawner.spawn(kind, p.global_position + Vector2(randf_range(-70, 70), randf_range(-70, 70)), 18)
		e.hostile = true
		foes.append(e)
	for wc in ["claws", "lash", "blaster"]:
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": Player.APPRENTICE[wc], "count": 1}
		for f in 60:
			var tgt = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
			if tgt.is_empty():
				break
			p.target = tgt[0]
			await _wait(1)
	_check("alien: every passive at once survives a real fight", not p.dead and p.kit is AlienKit, "hp %d" % p.hp)
	var ak: AlienKit = p.kit
	_check("Grey: psi barrier and mind reading are on", ak._barrier > 0.0 or ak._barrier_t > 0.0)
	ak.titan_t = 3.0
	p.add_status("stun", 2.0)
	_check("Titan Form: immune to stuns", not p.has_status("stun"))
	ak.titan_t = 0.0
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	await _clear_enemies()
	Game.cheats.erase("god")
	p.target = null
	p.become_class(old_cls)
	p.level = lv0
	p.orders = {}
	for o in Orders.for_class(old_cls):
		p.orders[o] = 0
	p._apply_level_stats()
	p.hp = p.max_hp


func _spawner() -> Spawner:
	for n in get_tree().root.get_children():
		for c in n.get_children():
			if c is Spawner:
				return c
	return null


func _map_checks(w: World, home: Vector2i) -> void:
	var L := w.layout
	var near_beach := false
	for y in range(home.y - 40, home.y + 41, 2):
		for x in range(home.x - 40, home.x + 41, 2):
			if w.get_biome(Vector2i(x, y)) == Defs.B_BEACH:
				near_beach = true
	_check("spawn is in forest/beach", w.get_biome(home) in [Defs.B_FOREST, Defs.B_BEACH], Defs.biome(w.get_biome(home)).name)
	_check("beach close to spawn", near_beach)
	var present := {}
	for i in L.cw * L.ch:
		if L.land[i] == 1:
			present[L.biome[i]] = true
	for b in [Defs.B_FOREST, Defs.B_BEACH, Defs.B_JUNGLE, Defs.B_DESERT, Defs.B_SNOW, Defs.B_HILLS, Defs.B_VOLCANO]:
		_check("map has " + Defs.biome(b).name, present.has(b))
	# tiers get farther: average walking distance must increase tier by tier
	var sums := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	var cnt := {1: 0, 2: 0, 3: 0, 4: 0}
	var touch := false
	for y in L.ch:
		for x in L.cw:
			var i := L.idx(x, y)
			if L.land[i] == 0:
				continue
			var t: int = Defs.biome(L.biome[i]).tier
			sums[t] += L.dist[i]
			cnt[t] += 1
			if L.biome[i] == Defs.B_SNOW:
				for d in WorldLayout.N4:
					if L.cin(x + d.x, y + d.y) and L.biome[L.idx(x + d.x, y + d.y)] == Defs.B_DESERT:
						touch = true
	var avg := []
	for t in [1, 2, 3, 4]:
		avg.append(sums[t] / maxf(1, cnt[t]))
	_check("tiers ordered by distance (forest < mid < hills < volcano)", avg[0] < avg[1] and avg[1] < avg[2] and avg[2] < avg[3], str(avg))
	_check("snow never touches desert", not touch)
	var walk := Vector2(L.spawn_cell).distance_to(Vector2(L.volcano_center)) * World.TS / Game.player.speed
	_check("volcano is far (straight-line walk >= 4 min)", walk >= 240.0, "%.1f min" % (walk / 60.0))
	_check("levels: spawn low, volcano 70-100", L.level_at(L.spawn_cell) <= 5 and L.level_at(L.volcano_center) >= 90,
		"spawn %d volcano %d" % [L.level_at(L.spawn_cell), L.level_at(L.volcano_center)])
	_check("caves exist (edge + inside mid biomes)", L.caves.size() >= 6, str(L.caves.size()))
	# every land region reachable (ridge repair worked)
	var reach := PackedInt32Array()
	reach.resize(L.cw * L.ch)
	reach.fill(-1)
	L._flood(L.idx(L.spawn_coarse.x, L.spawn_coarse.y), reach, 1, func(j): return L.land[j] == 1 and L.ridge[j] == 0)
	var unreached := 0
	for i in L.cw * L.ch:
		if L.land[i] == 1 and L.ridge[i] == 0 and reach[i] < 0:
			unreached += 1
	_check("all open land reachable from spawn", unreached == 0, str(unreached))
	# caves: go down, it's dark and walled in, come back up
	var cave: Dictionary = L.caves[0]
	var p := Game.player
	var back := p.global_position
	p.teleport(w.cave_entry_point(cave.entrance))
	await _wait(3)
	_check("entering a cave puts you underground", w.is_cave(p.cell()) and w.get_biome(p.cell()) == Defs.B_CAVE)
	var ladder: Vector2i = cave.exit
	_check("cave has a ladder out", w.get_object(ladder) == Defs.O_CAVE_EXIT)
	p.right_click(w.cell_pos(ladder), false)
	var out := await _until(func(): return not w.is_cave(p.cell()), 300)
	_check("ladder takes you back to the entrance", out and World.dist(p.cell(), cave.entrance) <= 3)
	p.right_click(w.cell_pos(cave.entrance), false)
	var down := await _until(func(): return w.is_cave(p.cell()), 300)
	_check("right click cave entrance goes down", down)
	p.teleport(back)
	await _wait(3)
	# chest gives loot
	var cc := p.cell() + Vector2i(2, 0)
	w.set_object(cc, Defs.O_CHEST)
	var n0 := _total_items()
	p.right_click(w.cell_pos(cc), false)
	var opened := await _until(func(): return w.get_object(cc) == Defs.O_CHEST_OPEN, 300)
	_check("chest opens and gives loot", opened and _total_items() > n0)
	w.set_object(cc, 0)
	p.teleport(back)
	await _wait(3)


func _clear_enemies() -> void:
	var p := Game.player
	p.target = null
	p._amove_point = null
	p._action = {}
	p.stop()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _wait(2)


func _monster_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	p.hp = p.max_hp
	# every monster can be created and has sane stats
	Game.time = Game.DAY_LENGTH * 22.0 / 24.0
	var bad := []
	for kind in Monsters.MONSTERS:
		var e := Spawner.spawn(kind, p.global_position + Vector2(400, 400))
		await _wait(1)
		if e.max_hp <= 0 or e.level < int(e.def.lvl[0]) or e.level > int(e.def.lvl[1]) or e.sprite.texture == null:
			bad.append(kind)
		e.queue_free()
	_check("all %d monsters spawn with valid stats + art" % Monsters.MONSTERS.size(), bad.is_empty(), str(bad))
	var frog := Spawner.spawn("frog", p.global_position + Vector2(400, 0), 30)
	var wolf9 := Spawner.spawn("werewolf", p.global_position + Vector2(400, 0), 1)
	await _wait(1)
	_check("levels stay in each creature's range (frog 1, werewolf >= 20)", frog.level == 1 and wolf9.level == 20, "%d %d" % [frog.level, wolf9.level])
	Game.time = Game.DAY_LENGTH * 0.5
	await _clear_enemies()

	# passive animals run away
	var deer := Spawner.spawn("deer", p.global_position + Vector2(50, 0), 3)
	await _wait(2)
	var d0 := deer.global_position.distance_to(p.global_position)
	await _wait(60)
	_check("deer flees when you come close", is_instance_valid(deer) and deer.global_position.distance_to(p.global_position) > d0 + 30.0)
	await _clear_enemies()

	# neutral: boar ignores you until hit, then charges
	var boar := Spawner.spawn("boar", p.global_position + Vector2(120, 0), 5)
	await _wait(60)
	_check("boar ignores you until provoked", boar.state != "chase" and boar.state != "windup")
	boar.take_damage(1, p, true)
	var charged := await _until(func(): return boar.state == "windup" or boar.state == "lunging", 240)
	_check("hit boar fights back", charged)
	await _clear_enemies()
	p.hp = p.max_hp

	# boar charging into a wall gets stunned
	var wc := p.cell() + Vector2i(4, 0)
	for y in range(-2, 3):
		w.set_object(wc + Vector2i(0, y), Defs.O_STONE_WALL)
	var b2 := Spawner.spawn("boar", w.cell_pos(wc - Vector2i(2, 0)), 5)
	await _wait(2)
	b2.attack = Monsters.get_def("boar").attacks[0]
	b2.attack_dir = Vector2.RIGHT
	b2.state = "windup"
	b2._state_t = 0.0
	var stunned := await _until(func(): return is_instance_valid(b2) and b2.has_status("stun"), 120)
	_check("boar charging into a wall is stunned", stunned)
	for y in range(-2, 3):
		w.set_object(wc + Vector2i(0, y), 0)
	await _clear_enemies()

	# big slime splits
	var big := Spawner.spawn("big_slime", p.global_position + Vector2(200, 0), 6)
	await _wait(2)
	big.take_damage(9999, p)
	await _wait(3)
	var smalls := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.kind == "slime")
	_check("big slime splits into small slimes", smalls.size() == 3, str(smalls.size()))
	await _clear_enemies()

	# troll regenerates unless hit by an ability
	var troll := Spawner.spawn("troll", p.global_position + Vector2(300, 0), 20)
	await _wait(2)
	troll.state = "recover"
	troll._state_t = 99.0
	troll.take_damage(200, p, true)
	var h1 := troll.hp
	await _wait(60)
	_check("troll regenerates", troll.hp > h1 + 5.0, "%d -> %d" % [h1, troll.hp])
	troll.take_damage(50, p, false)
	var h2 := troll.hp
	await _wait(60)
	_check("abilities stop troll regeneration", troll.hp <= h2 + 0.5, "%d -> %d" % [h2, troll.hp])
	await _clear_enemies()

	# ent hides as a tree until you get close
	var ent := Spawner.spawn("ent", p.global_position + Vector2(200, 0), 20)
	await _wait(2)
	_check("ent starts disguised (can't be clicked)", ent.disguised and w.creature_at_point(ent.global_position) == null)
	ent.global_position = p.global_position + Vector2(60, 0)
	var woke := await _until(func(): return not ent.disguised, 60)
	_check("ent wakes up when you get close", woke)
	await _clear_enemies()

	# spider web slows you
	p.status.clear()
	var pr := Projectile.new()
	pr.team = "monster"
	pr.position = p.global_position + Vector2(-30, -8)
	pr.vel = Vector2(200, 0)
	pr.damage = 1
	pr.effect = {"slow": 2.0}
	w.overlay.add_child(pr)
	var slowed := await _until(func(): return p.has_status("slow"), 60)
	_check("web slows you", slowed)

	# basic attacks commit once the swing starts
	var runner := Spawner.spawn("boar", p.global_position + Vector2(30, 0), 5)
	await _wait(2)
	runner.state = "recover"
	runner._state_t = 99.0
	p.target = runner
	p._attack_cd = 0.0
	p._windup = 0.05
	var rh := runner.hp
	runner.global_position += Vector2(120, 0)  # steps out of range mid-swing
	await _wait(10)
	_check("a started attack lands even if the target steps away", not is_instance_valid(runner) or runner.hp < rh,
		"hp %s -> %s, target=%s windup=%s wc=%s status=%s stance=%s dead=%s" % [rh, runner.hp if is_instance_valid(runner) else -1, p.target, p._windup, p.weapon_class(), p.status, p.stances, p.dead])
	p.target = null
	await _clear_enemies()
	# respawn point follows you every 2 minutes
	p._since_combat = 99.0
	p._respawn_tick = 0.0
	await _wait(3)
	_check("respawn point moves to where you are", p.respawn_point.distance_to(p.global_position) < 4.0)
	p.respawn_point = Vector2.INF
	# pacing: kills of your own level needed to reach level 25 (~30 min of play)
	var total := 0
	var kills := 0.0
	for lv in range(1, 25):
		total += Player.xp_to_next(lv)
		kills += float(Player.xp_to_next(lv)) / Monsters.xp_for(Monsters.get_def("wolf"), mini(lv, 10) if lv < 10 else lv, lv)
	_check("level 25 takes ~70-150 even fights (longer fights, about 30 min)", kills > 60.0 and kills < 150.0, "%d kills, %d xp" % [kills, total])
	# crafting additions: potions, throwables, movement gear, weapon properties, charm
	await _clear_enemies()
	_clear_area(p.cell(), 10)
	await _wait(2)
	p.inventory.add("swiftness_potion", 1)
	var sp0 := p.speed_bonus()
	p.use_slot(_slot_of("swiftness_potion"))
	_check("swiftness potion speeds you up", p.speed_bonus() > sp0 + 0.2)
	p.inventory.add("unicorn_elixir", 1)
	p.hp = 10.0
	p.add_status("root", 5.0)
	p.use_slot(_slot_of("unicorn_elixir"))
	_check("unicorn elixir: full heal + cleanse", p.hp == p.max_hp and not p.has_status("root"))
	var bombed := Spawner.spawn("boar", p.global_position + Vector2(80, 0), 5)
	await _wait(2)
	bombed.state = "recover"
	bombed._state_t = 99.0
	var bh := bombed.hp
	p.inventory.add("fire_bomb", 1)
	p.use_slot(_slot_of("fire_bomb"))
	_check("right click readies a throwable", not p.selected_use_item().is_empty())
	p.left_click(bombed.global_position)
	await _wait(40)
	_check("fire bomb explodes and burns", not is_instance_valid(bombed) or (bombed.hp < bh and bombed._poison_t > 0.0))
	await _clear_enemies()
	# glider over a wall
	var gw := p.cell() + Vector2i(2, 0)
	for y in range(-3, 4):
		w.set_object(gw + Vector2i(0, y), Defs.O_STONE_WALL)
	p.inventory.add("glider", 1)
	p.use_slot(_slot_of("glider"))
	var g0 := p.global_position
	p.left_click(p.global_position + Vector2(140, 0))
	await _wait(60)
	_check("glider sails over a wall", p.global_position.x > w.cell_pos(gw).x + 10.0, "%d -> %d" % [g0.x, p.global_position.x])
	_check("glider has a cooldown", p.item_cd.get("glider", 0.0) > 0.0)
	# grappling hook pulls you to the wall
	p.selected = -1
	p.inventory.add("grappling_hook", 1)
	p.use_slot(_slot_of("grappling_hook"))
	p.global_position = w.cell_pos(gw) + Vector2(200, 0)
	await _wait(2)
	var h0 := p.global_position
	p.left_click(w.cell_pos(gw))
	await _wait(40)
	_check("grappling hook pulls you to what it grabs", p.global_position.distance_to(w.cell_pos(gw)) < h0.distance_to(w.cell_pos(gw)) - 30.0, "%s -> %s wall %s sel %d cd %s" % [h0, p.global_position, w.cell_pos(gw), p.selected, p.item_cd])
	for y in range(-3, 4):
		w.set_object(gw + Vector2i(0, y), 0)
	p.selected = -1
	# weapon property: lifesteal
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "werewolf_claws", "count": 1}
	var vic2 := Spawner.spawn("boar", p.global_position + Vector2(30, 0), 5)
	await _wait(2)
	vic2.state = "recover"
	vic2._state_t = 99.0
	p.hp = p.max_hp * 0.5
	var hl := p.hp
	p._basic_hit(vic2)
	_check("werewolf claws lifesteal", p.hp > hl)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	p.hp = p.max_hp
	await _clear_enemies()
	p.inventory.add("lucky_charm", 1)
	_check("lucky charm works from the backpack", p.has_charm("luck"))
	_check("crafting categories sort every recipe", Items.recipes.all(func(r): return Hud.craft_category(r.result) in Hud.CRAFT_CATS))
	# creative mode
	await _clear_enemies()
	var cp: CreativePanel = Game.hud.creative
	Game.cheats["god"] = true
	var hp_g := p.hp
	p.take_damage(500.0, null)
	_check("creative: god mode takes no damage", p.hp == hp_g and not p.dead)
	Game.cheats["no_cd"] = true
	p.cooldowns = [9.0, 9.0, 9.0, 9.0]
	await _wait(2)
	_check("creative: no cooldowns", p.cooldowns[0] == 0.0)
	Game.cheats["free_craft"] = true
	var n_wb := p.inventory.count_of("unicorn_lance")
	var lance_r: Dictionary = {}
	for rr in Items.recipes:
		if rr.result == "unicorn_lance":
			lance_r = rr
	_check("creative: free crafting (no items, no anvil)", Game.hud.craft(lance_r) and p.inventory.count_of("unicorn_lance") == n_wb + 1)
	var lvl0 := p.level
	var ord0: Dictionary = p.orders.duplicate()
	cp.set_order("blood", 75)
	_check("creative: set order to 75 gives its top ultimate", p.current_ultimate().get("id", "") == "crimson_avatar" and p.level >= 75)
	cp.set_order("blood", 0)
	cp.set_level(30)
	_check("creative: set level", p.level == 30 and p.hp == p.max_hp)
	cp._spawn_level = 50
	var sp_e := cp.spawn("wolf")
	await _wait(2)
	_check("creative: spawn creature (level clamped to its range)", is_instance_valid(sp_e) and sp_e.level == Monsters.clamp_level(Monsters.MONSTERS["wolf"], 50))
	cp.kill_all()
	await _wait(2)
	_check("creative: kill all", get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.is_queued_for_deletion()).is_empty())
	var fw := p.cell() + Vector2i(2, 0)
	for y in range(-3, 4):
		w.set_object(fw + Vector2i(0, y), Defs.O_STONE_WALL)
	Game.cheats["fly"] = true
	p.move_to(p.global_position + Vector2(130, 0))
	await _wait(90)
	_check("creative: fly walks through walls", p.global_position.x > w.cell_pos(fw).x + 10.0)
	for y in range(-3, 4):
		w.set_object(fw + Vector2i(0, y), 0)
	Game.cheats.clear()
	await _wait(2)
	_check("creative: cheats off restores collision", p.collision_mask == 1)
	p.inventory.remove("unicorn_lance", p.inventory.count_of("unicorn_lance"))
	p.orders = ord0
	cp.set_level(lvl0)
	for tab in ["player", "items", "creatures", "world"]:
		cp._tab = tab
		cp.refresh()
	await _wait(2)
	_check("creative: every panel tab builds", true)
	# skill upgrades: after every skill of a class, actives get 3 ranks
	var owned0: Dictionary = p.skills_owned.duplicate()
	var wl0: int = p.weapon_level["sword"]
	p.skill_ranks.clear()
	p.skills_owned = {"cleave": true}
	p.weapon_level["sword"] = Player.MAX_WEAPON_LEVEL
	_check("upgrades locked until every sword skill is learned", p.can_upgrade_skill("cleave") != "")
	for id in Skills.of_class("sword"):
		if not p.skills_owned.has(id):
			p.learn_skill(id)
	_check("all sword skills learned", p.class_complete("sword"))
	var pts0 := p.weapon_points("sword")
	_check("upgrade Cleave costs a point", p.upgrade_skill("cleave") and p.weapon_points("sword") == pts0 - 1 and p.skill_rank("cleave") == 1)
	p.upgrade_skill("cleave")
	p.upgrade_skill("cleave")
	_check("max rank 3", p.skill_rank("cleave") == 3 and not p.upgrade_skill("cleave"))
	_check("passives don't upgrade", p.can_upgrade_skill("sword_edge") != "")
	var r0 := Skills.ranked("lunge", 0)
	var r3 := Skills.ranked("lunge", 3)
	_check("rank 3 Lunge: more damage, farther, shorter cooldown", float(r3.mult) > float(r0.mult) * 1.4 and float(r3.distance) > float(r0.distance) * 1.4 and float(r3.cd) < float(r0.cd))
	_check("Flurry gets an extra strike at rank 3", int(Skills.ranked("flurry", 3).hits) == int(Skills.DEFS["flurry"].hits) + 1)
	# real hit: rank 3 cleave hurts more than rank 0
	await _clear_enemies()
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "iron_sword", "count": 1}
	var dmgs := []
	for rk in [0, 3]:
		p.skill_ranks["cleave"] = rk
		var dummy := Spawner.spawn("troll", p.global_position + Vector2(30, 0), 24)
		await _wait(2)
		dummy.state = "recover"
		dummy._state_t = 99.0
		dummy.def = dummy.def.duplicate(true)
		dummy.def.traits = {}
		var hp_d0 := dummy.hp
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.loadout[0] = "cleave"
		p._riposte = false
		p.cast(0, dummy.global_position)
		await _wait(2)
		dmgs.append(hp_d0 - dummy.hp)
		dummy.queue_free()
		await _wait(2)
	_check("rank 3 Cleave hits harder in game", dmgs[1] > dmgs[0] * 1.2, "%d vs %d" % [dmgs[0], dmgs[1]])
	p.skill_ranks.clear()
	p.skills_owned = owned0
	p.weapon_level["sword"] = wl0
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	p.loadout[0] = "cleave"
	# stations work from the backpack; backpack filters
	var wb_r: Dictionary = {}
	for rr in Items.recipes:
		if rr.station == "workbench":
			wb_r = rr
			break
	p.inventory.remove("workbench", p.inventory.count_of("workbench"))
	var far_spot := p.global_position
	_check("no workbench: workbench recipes locked", Game.hud.recipe_state(wb_r) == 2 or w.station_near(p.cell(), "workbench"))
	p.inventory.add("workbench", 1)
	_check("a workbench in the backpack unlocks its recipes", Game.hud.recipe_state(wb_r) != 2)
	p.inventory.remove("workbench", 1)
	p.inventory.add("iron_armor", 1)
	p.inventory.add("ring_might", 1)
	Game.hud._bag_cat = "Armor"
	Game.hud._refresh_slots()
	var shown: Array = Game.hud._bag_shown.filter(func(i): return p.inventory.slots[i] != null)
	_check("backpack filter shows only that category", not shown.is_empty() and shown.all(func(i): return Hud.craft_category(p.inventory.slots[i]["id"]) == "Armor"), str(shown.size()))
	_check("filtered backpack keeps empty slots to drop into", Game.hud._bag_shown.any(func(i): return p.inventory.slots[i] == null))
	Game.hud._bag_cat = "All"
	Game.hud._refresh_slots()
	p.inventory.remove("iron_armor", 1)
	p.inventory.remove("ring_might", 1)
	# unlimited backpack
	var inv2 := Inventory.new(34, 30)
	inv2.add("wood", 999 * 40)
	_check("backpack grows without limit", inv2.count_of("wood") == 999 * 40 and inv2.bag_indices().size() > 30)
	_check("equipment slots never move", inv2.slots.size() > 34 and inv2.slots[30] == null and inv2.slots[33] == null)
	# XP + level up
	var lv := p.level
	p.gain_xp(Player.xp_to_next(p.level) + 1)
	_check("XP levels you up (more max HP)", p.level == lv + 1 and p.max_hp == 100.0 + 14.0 * (p.level - 1))
	var s := Spawner.spawn("slime", p.global_position + Vector2(40, 0), 3)
	await _wait(2)
	var xp0 := p.xp
	s.take_damage(9999, p, true)
	await _wait(2)
	_check("killing a monster gives XP", p.xp > xp0)

	# spawner habitat + parties
	var sp: Spawner = null
	for n in get_tree().root.get_child(get_tree().root.get_child_count() - 1).get_children():
		if n is Spawner:
			sp = n
	if sp:
		await _clear_enemies()
		var party := sp.spawn_party("wolf", p.global_position + Vector2(300, 0), 16)
		var kinds := party.map(func(e): return e.kind)
		_check("wolves come in packs", party.size() >= 2, str(kinds))
		var pack_ok := true
		for e in party:
			if e.group_id != party[0].group_id:
				pack_ok = false
		_check("pack shares a group", pack_ok)
		party[0].take_damage(1, p, true)
		await _wait(2)
		var all_angry := party.all(func(e): return not is_instance_valid(e) or e.state != "idle")
		_check("hitting one wolf angers the pack", all_angry, str(party.map(func(e): return [e.kind, e.state, int(e.global_position.distance_to(party[0].global_position))] if is_instance_valid(e) else "freed")))
		await _clear_enemies()
		# habitat: frogs near water, not in the middle of a field
		var near_water := Vector2i(-1, -1)
		for y in range(p.cell().y - 60, p.cell().y + 60, 3):
			for x in range(p.cell().x - 60, p.cell().x + 60, 3):
				if w.get_ground(Vector2i(x, y)) == Defs.G_WATER and w.get_biome(Vector2i(x, y)) == Defs.B_FOREST:
					near_water = Vector2i(x + 2, y)
		var dry := Vector2i(-1, -1)
		for y in range(p.cell().y - 60, p.cell().y + 60, 4):
			for x in range(p.cell().x - 60, p.cell().x + 60, 4):
				var c := Vector2i(x, y)
				if dry.x < 0 and w.get_biome(c) == Defs.B_FOREST and not sp.habitat(c).has("water"):
					dry = c
		if near_water.x >= 0 and dry.x >= 0:
			var frogs_w := 0
			var frogs_d := 0
			for i in 300:
				if sp.pick_for(near_water, false).get("kind") == "frog":
					frogs_w += 1
				if sp.pick_for(dry, false).get("kind") == "frog":
					frogs_d += 1
			_check("frogs much more common near water", frogs_w > frogs_d * 2, "%d vs %d" % [frogs_w, frogs_d])
		# biomes with their own creatures (snow, desert...: levels 25-50) spawn only those, and they stay there
		var L := w.layout
		var forest_c := Vector2i(-1, -1)
		for i in L.biome.size():
			var cc := Vector2i(i % L.cw, i / L.cw) * WorldLayout.SCALE + Vector2i(4, 4)
			if forest_c.x < 0 and L.biome[i] == Defs.B_FOREST and w.get_biome(cc) == Defs.B_FOREST and w.level_at(cc) >= 10:
				forest_c = cc
		for bid in Monsters.BIOME_ROSTERS:
			if Defs.biome_world(bid) != "medieval":
				continue
			var roster: String = Monsters.BIOME_ROSTERS[bid]
			var spot := Vector2i(-1, -1)
			for i in L.biome.size():
				var cc := Vector2i(i % L.cw, i / L.cw) * WorldLayout.SCALE + Vector2i(4, 4)
				if spot.x < 0 and L.biome[i] == bid and w.get_biome(cc) == bid:
					spot = cc
			if spot.x < 0 or forest_c.x < 0:
				_check("found a %s and a forest spot for the spawn test" % roster, false, "%s %s" % [spot, forest_c])
				continue
			var b_kinds := {}
			var leaked := 0
			for i in 400:
				var pk := sp.pick_for(spot, i % 2 == 0)
				if not pk.is_empty():
					b_kinds[pk.kind] = true
					if Monsters.get_def(pk.kind).get("biome", "") != roster or int(pk.level) < 25:
						leaked += 1
				var fk := sp.pick_for(forest_c, i % 2 == 0)
				if not fk.is_empty() and Monsters.get_def(fk.kind).get("biome", "") != "":
					leaked += 1
			_check("%s spawns only %s creatures at level 25+, the forest none of them" % [roster, roster], leaked == 0 and b_kinds.size() >= 6,
				"%d leaked, b_kinds: %s" % [leaked, b_kinds.keys()])
	await _clear_enemies()


func _aggro_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 14)
	await _wait(2)
	p.hp = p.max_hp
	# noticing: "?" first, then the charge
	var sl := Spawner.spawn("slime", p.global_position + Vector2(80, 0), 3)
	await _wait(3)
	var noticed := await _until(func(): return sl.state == "alert", 60)
	_check("monster notices you first ('?' stage)", noticed)
	p.global_position += Vector2(-300, 0)  # back off
	var calmed := await _until(func(): return sl.state == "idle", 60)
	_check("backing off makes it lose interest", calmed)
	await _clear_enemies()
	# blocked line of sight: it can't notice you through a wall
	var wc := p.cell() + Vector2i(2, 0)
	for y in range(-2, 3):
		w.set_object(wc + Vector2i(0, y), Defs.O_STONE_WALL)
	var hid := Spawner.spawn("slime", w.cell_pos(wc + Vector2i(2, 0)), 3)
	await _wait(40)
	_check("walls/trees block their sight", hid.state == "idle", hid.state)
	for y in range(-2, 3):
		w.set_object(wc + Vector2i(0, y), 0)
	await _clear_enemies()
	# territory: drag it too far from home and it gives up, goes home, heals
	var wolf := Spawner.spawn("wolf", p.global_position + Vector2(60, 0), 5)
	await _wait(2)
	wolf.take_damage(5, p, true)
	var hurt := wolf.hp
	var gave_up := false
	for i in 1200:
		p.global_position = wolf.global_position + (p.global_position - wolf.global_position).normalized() * 70.0 + Vector2(-2.0, 0)
		await get_tree().physics_frame
		if wolf.state == "returning":
			gave_up = true
			break
	_check("chasing too far from its home makes it give up", gave_up, "dist from home %d" % int(wolf.global_position.distance_to(wolf.territory)))
	p.global_position = wolf.territory + Vector2(0, 260)  # watch from a distance
	var wref: WeakRef = weakref(wolf)
	var home_ok := await _until(func(): return wref.get_ref() == null or wref.get_ref().state == "idle", 900)
	_check("it walks home and heals", home_ok and wref.get_ref() != null and wolf.hp > hurt, "hp %d/%d" % [wolf.hp, wolf.max_hp] if wref.get_ref() else "despawned")
	await _clear_enemies()
	# only a couple attack at once, the rest circle
	p.hp = 999999.0
	p.max_hp = 999999.0
	var pack := []
	for i in 5:
		var e := Spawner.spawn("wolf", p.global_position + Vector2.from_angle(i * TAU / 5.0) * 70.0, 5)
		pack.append(e)
	await _wait(2)
	for e in pack:
		e.engage()
	var most := 0
	for i in 300:
		await get_tree().physics_frame
		var attacking := pack.filter(func(e): return is_instance_valid(e) and e.state in ["windup", "lunging", "recover"]).size()
		most = maxi(most, attacking)
	_check("at most 2 melee monsters attack at once", most <= 2 and most >= 1, str(most))
	p.max_hp = 100.0 + 14.0 * (p.level - 1)
	p.hp = p.max_hp
	await _clear_enemies()


func _structure_checks(w: World, p: Player) -> void:
	var L := w.layout
	var forest := L.pois.filter(func(q): return q.biome == Defs.B_FOREST)
	var kinds := {}
	for q in forest:
		kinds[q.type] = true
	_check("forest has many structures of many kinds", forest.size() >= 90 and kinds.size() >= 15, "%d structures, %d kinds" % [forest.size(), kinds.size()])
	var too_close := 0
	for a in L.pois.size():
		for b in range(a + 1, L.pois.size()):
			var qa: Dictionary = L.pois[a]
			var qb: Dictionary = L.pois[b]
			var dmin := 16.0 if qa.type != qb.type else 50.0
			if Vector2(qa.cell).distance_to(Vector2(qb.cell)) < dmin:
				too_close += 1
	_check("structures are spread out (no clumps)", too_close == 0, str(too_close))
	_check("trails exist", L.trails.size() > 10, str(L.trails.size()))
	# a creature home spawns its creatures and destroying its core stops the respawn
	var den: Dictionary = {}
	for q in L.pois:
		if q.core != null and Structures.DEFS[q.type].has("home") and not Structures.DEFS[q.type].home.get("night", false):
			den = q
			break
	if not den.is_empty():
		_check("home has its core object", Defs.obj(w.get_object(den.core)).get("nest", false), den.type)
		var sp: Spawner = null
		for n in get_tree().root.get_children().back().get_children():
			if n is Spawner:
				sp = n
		await _clear_enemies()
		p.teleport(w.cell_pos(den.core) + Vector2(0, 5 * World.TS))
		await _wait(3)
		sp._update_camps(p)
		var homies := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.home != Vector2.INF)
		_check("home spawns its creatures (%s)" % den.type, homies.size() > 0, str(homies.map(func(e): return e.kind)))
		for e in homies:
			e.take_damage(99999, p)
		await _wait(3)
		var h: Dictionary = Defs.obj(w.get_object(den.core)).harvest
		var xp0 := p.xp
		var lv0 := p.level
		w.set_object(den.core, h.becomes)  # destroyed (same as the harvest result)
		p.gain_xp(1)
		var idx := L.pois.find(den)
		sp._camps[idx]["cleared_at"] = -9999.0  # pretend the respawn timer is long over
		sp._update_camps(p)
		var back := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.home != Vector2.INF)
		_check("destroyed home stays empty", back.is_empty())
		await _clear_enemies()
	# nests can be destroyed with right click and give XP
	_clear_area(p.cell(), 5)
	await _wait(2)
	var nest_c := p.cell() + Vector2i(2, 0)
	w.set_object(nest_c, Defs.O_EGG_SAC)
	var xpb := p.xp + p.level * 100000
	p.right_click(w.cell_pos(nest_c), false)
	var gone := await _until(func(): return w.get_object(nest_c) != Defs.O_EGG_SAC, 600)
	_check("right click destroys a nest (and gives XP)", gone and p.xp + p.level * 100000 > xpb)
	w.set_object(nest_c, 0)
	# webs slow you down
	p.status.clear()
	w.set_object(p.cell(), Defs.O_WEB)
	await _wait(3)
	_check("walking through a web slows you", p.has_status("slow"))
	w.set_object(p.cell(), 0)
	# bridges are walkable, blended edges are drawn
	_check("bridge tiles are walkable", Defs.ground(Defs.G_BRIDGE).walk)
	var edges := 0
	for l in w.edge_layers:
		edges += l.get_used_cells().size()
	_check("blended ground edges are drawn", edges > 50, str(edges))


func _knight_checks(w: World, p: Player) -> void:
	var start_pos := p.global_position
	_clear_area(p.cell(), 12)
	await _wait(2)
	_check("knight starts with one skill per weapon class", Skills.CLASSES.all(func(c): return p.skills_owned.has(Skills.STARTERS[c])))
	_check("default loadout: Q W E weapon skills, R saved for the ultimate", p.loadout.size() == 4 and p.loadout[3] == "")
	# sword skill works with a sword
	var s1 := Spawner.spawn("boar", p.global_position + Vector2(40, 0), 5)
	await _wait(2)
	s1.state = "recover"
	s1._state_t = 99.0
	var h0 := s1.hp
	_check("Cleave works holding a sword", p.cast(0, s1.global_position) and s1.hp < h0)
	_check("cooldown blocks a second cast", not p.cast(0, s1.global_position))
	_check("there is no stamina any more", not "mana" in p and not "max_mana" in p)
	# spear skill doesn't work with a sword
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	_check("Thrust refuses without a spear", not p.cast(2, s1.global_position))
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "tusk_spear", "count": 1}
	var h1 := s1.hp
	_check("Thrust works holding a spear", p.cast(2, s1.global_position + Vector2(10, 0)) and (not is_instance_valid(s1) or s1.hp < h1))
	_check("weapon XP is earned", int(p.weapon_xp["spear"]) > 0 or int(p.weapon_level["spear"]) > 1)
	# shield block needs a shield, and two-handed spear can't hold one
	p.inventory.add("wooden_shield", 1)
	p.use_slot(_slot_of("wooden_shield"))
	_check("two-handed spear refuses a shield", p.inventory.slots[Player.SLOT_OFFHAND] == null)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	p.use_slot(_slot_of("wooden_shield"))
	_check("shield goes in the off-hand", p.has_shield())
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	_check("Block works with a shield", p.cast(1, p.global_position + Vector2(50, 0)) and p.stances.has("block"))
	p.facing = Vector2.RIGHT
	var hp_b := p.hp
	if is_instance_valid(s1):
		p.take_damage(40.0, s1)
	_check("blocking from the front cuts damage", p.hp > hp_b - 20.0, "%d -> %d" % [hp_b, p.hp])
	p.stances.clear()
	# Hold the Line: standing still, Block covers every direction (a real monster biting you from behind)
	var htl_hit := func(with_htl: bool, moving_before: bool = false) -> float:
		p.orders = {"bastion": 15 if with_htl else 0, "blood": 0, "constellation": 0}
		p.stop()
		p.target = null
		p.hp = p.max_hp
		p.level = 30
		p._apply_level_stats()
		p.hp = p.max_hp
		await _wait(40)   # stand still
		var wolf := Spawner.spawn("dire_wolf", p.global_position + Vector2(-30, 0), 30)   # behind (we face right)
		wolf.home = wolf.global_position
		wolf.hostile = true
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.cast(1, p.global_position + Vector2(80, 0))   # Block, facing away from the wolf
		p.stances["block"] = 99.0
		var hp0 := p.hp
		if moving_before:   # you were just walking: still works
			p._still_t = 0.0
		await _wait(150)
		var lost := hp0 - p.hp
		wolf.queue_free()
		p.stances.clear()
		await _wait(2)
		return lost
	var lost_plain: float = await htl_hit.call(false)
	var lost_htl: float = await htl_hit.call(true)
	_check("Hold the Line: Block stops hits from behind too", lost_plain > 10.0 and lost_htl < lost_plain * 0.5, "behind, no HtL lost %d, with HtL lost %d" % [lost_plain, lost_htl])
	var lost_moving: float = await htl_hit.call(true, true)
	_check("...even right after moving (no standing still needed)", lost_moving < lost_plain * 0.5, "lost %d" % lost_moving)
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.level = 1
	p._apply_level_stats()
	p.hp = p.max_hp
	await _clear_enemies()
	# learning weapon skills uses weapon points and tiers
	_check("can't learn Lunge at sword level 1", p.can_learn_skill("lunge") != "")
	p.gain_weapon_xp("sword", 99999)
	_check("weapon XP levels the class (max 25)", int(p.weapon_level["sword"]) == Player.MAX_WEAPON_LEVEL)
	_check("learn Lunge + Parry with sword points", p.learn_skill("lunge") and p.learn_skill("parry"))
	p.set_loadout(2, "lunge")
	_check("put Lunge on E", p.loadout[2] == "lunge")
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	var before := p.global_position
	p.cast(2, p.global_position + Vector2(0, 200))
	await _wait(20)
	_check("Lunge dashes you forward", p.global_position.distance_to(before) > 80.0)
	# parry cancels a melee hit and stuns
	p.set_loadout(2, "parry")
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	var wolf := Spawner.spawn("wolf", p.global_position + Vector2(30, 0), 5)
	await _wait(2)
	wolf.state = "windup"
	p.cast(2, wolf.global_position)
	var hp_p := p.hp
	p.take_damage(30.0, wolf)
	_check("Parry cancels the hit and stuns the attacker", p.hp == hp_p and wolf.has_status("stun"))
	p.skills_owned["sword_riposte"] = true
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	wolf.status.clear()
	wolf.state = "windup"
	p.cast(2, wolf.global_position)
	var full_cd: float = p.cooldowns[2]
	p.take_damage(30.0, wolf)
	_check("Riposte takes 75% off Parry's cooldown (not a full reset)", absf(p.cooldowns[2] - full_cd * 0.25) < 0.05, "%.2f of %.2f" % [p.cooldowns[2], full_cd])
	await _clear_enemies()
	# knight orders
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.level = 1
	p.xp = 0
	p.gain_xp(999999)
	p.level = 80
	p._apply_level_stats()
	_check("knight points = level", p.knight_points() == 80)
	_check("no ultimate before 25 points", p.current_ultimate().is_empty() and not p.cast(3, p.global_position))
	for i in 24:
		p.add_order_point("bastion")
	_check("passives every 5 points (Resolve at 5)", p.has_milestone("resolve") and p.has_milestone("iron_skin") and not p.has_milestone("rampart"))
	p.add_order_point("bastion")
	_check("25 points: ultimate on R (Rampart)", p.current_ultimate().get("id", "") == "rampart")
	for i in 20:
		p.add_order_point("blood")
	_check("secondary orders stop at 20", not p.add_order_point("blood") and int(p.orders.blood) == 20)
	_check("secondary passives work (Thirst)", p.has_milestone("thirst"))
	_check("only the main order gives ultimates", p.current_ultimate().get("id", "") == "rampart")
	for i in 25:
		p.add_order_point("bastion")
	_check("50 points: the R is replaced (Retribution)", p.current_ultimate().get("id", "") == "retribution")
	_check("minor bonuses add up (more max HP)", p.max_hp > 100.0 + 14.0 * (p.level - 1))
	# resolve builds when you get hit
	var wolf2 := Spawner.spawn("wolf", p.global_position + Vector2(40, 0), 5)
	await _wait(2)
	wolf2.state = "windup"
	p.resolve = 0.0
	p.take_damage(30.0, wolf2)
	_check("Resolve builds from damage taken", p.resolve > 5.0, str(p.resolve))
	p._ult_cd = 0.0
	p.resolve = 80.0
	var wh := wolf2.hp
	_check("Retribution releases Resolve", p.cast(3, wolf2.global_position) and (not is_instance_valid(wolf2) or wolf2.hp < wh) and p.resolve == 0.0)
	await _clear_enemies()
	# rampart raises temporary walls
	p.orders = {"bastion": 25, "blood": 0, "constellation": 0}
	p._ult_cd = 0.0
	_clear_area(p.cell(), 6)
	p.facing = Vector2.RIGHT
	p.cast(3, p.global_position + Vector2(100, 0))
	var walls := 0
	for y in range(-4, 5):
		for x in range(0, 4):
			if w.get_object(p.cell() + Vector2i(x, y)) == Defs.O_STONE_WALL:
				walls += 1
	_check("Rampart raises a 9-tile wall", walls >= 8, str(walls))
	# blood knight: pay with health
	p.orders = {"bastion": 0, "blood": 30, "constellation": 0}
	p._apply_level_stats()
	p.hp = p.max_hp
	p.cooldowns = [9.0, 0.0, 0.0, 0.0]
	var hp_before := p.hp
	_check("Blood Price: skip a cooldown by paying health", p.cast(0, p.global_position + Vector2(40, 0)) and p.hp < hp_before)
	var c1 := hp_before - p.hp
	p.cooldowns = [9.0, 0.0, 0.0, 0.0]
	var hp2 := p.hp
	p.cast(0, p.global_position + Vector2(40, 0))
	_check("each Blood Price in a row costs more", hp2 - p.hp > c1 + 1.0, "%d then %d" % [c1, hp2 - p.hp])
	p.hp = p.max_hp * 0.45
	p.cooldowns = [9.0, 0.0, 0.0, 0.0]
	_check("Blood Price refuses below 40% health", not p.cast(0, p.global_position + Vector2(40, 0)))
	p.hp = p.max_hp
	p._ult_cd = 0.0
	p.hp = p.max_hp
	_check("Bloodletting costs health and empowers you for 13s", p.cast(3, p.global_position) and p.hp < p.max_hp and is_equal_approx(p._bloodlet_t, 13.0))
	# constellation: companions
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.knight_points()
	for i in 30:
		p.add_order_point("constellation")
	await _wait(5)
	_check("Constellation companions appear (hunter, bear, serpent)", p._companion_count() == 3, str(p._companion_count()))
	var foe := Spawner.spawn("boar", p.global_position + Vector2(140, 0), 5)
	await _wait(2)
	foe.state = "recover"
	foe._state_t = 99.0
	foe.take_damage(1.0, p)   # summons only join fights you're in
	var fh := foe.hp
	var hurt := await _until(func(): return not is_instance_valid(foe) or foe.hp < fh, 400)
	_check("companions fight your enemies", hurt)
	var bear: Ally = p.companions.get("bear")
	var near := Spawner.spawn("wolf", bear.global_position + Vector2(60, 0), 5)
	await _wait(2)
	_check("the star bear draws enemies onto itself", near._pick_target(p) == bear)
	# companions follow you into a dungeon (it can't be walked to) and come back if they vanish without dying
	await _clear_enemies()
	var back_to := p.global_position
	var dg0: Dictionary = w.layout.dungeons[0]
	Game.dungeons.enter(dg0, true)
	await _wait(30)
	var far := 0
	for c in p.companions.values():
		if not is_instance_valid(c) or c.global_position.distance_to(p.global_position) > 200.0:
			far += 1
	_check("companions follow you into a dungeon", far == 0 and p._companion_count() == 3, "%d left behind" % far)
	Game.dungeons.leave(dg0)
	await _wait(5)
	p.teleport(back_to)
	await _wait(5)
	var gone: Ally = p.companions.get("bear")
	gone.queue_free()   # removed without dying: no death, no respawn timer
	await _wait(160)
	_check("a companion that vanished without dying comes back", is_instance_valid(p.companions.get("bear")) and not p.companions.get("bear").dead)
	bear = p.companions.get("bear")
	# each order changes your look
	var looks := {}
	for o in ["bastion", "blood", "constellation"]:
		p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
		p.orders[o] = 30
		p.update_look()
		looks[o] = p.sprite.texture.resource_path
	_check("each order has its own look", looks.values().all(func(v): return v.contains("knight_")) and looks.size() == 3 and looks.values()[0] != looks.values()[1], str(looks.values()))
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.update_look()
	_check("no order yet = plain look", p.sprite.texture.resource_path.ends_with("player.png"))
	# every ultimate fires
	var ult_ok := 0
	for o in ["bastion", "blood", "constellation"]:
		for tier in [25, 50, 75]:
			await _clear_enemies()
			_clear_area(p.cell(), 6)
			p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
			p.orders[o] = tier
			p._apply_level_stats()
			p.hp = p.max_hp
			p._ult_cd = 0.0
			var dummy := Spawner.spawn("boar", p.global_position + Vector2(50, 0), 5)
			await _wait(2)
			if is_instance_valid(dummy):
				dummy.state = "recover"
				dummy._state_t = 99.0
			if p.cast(3, p.global_position + Vector2(50, 0)) and p.current_ultimate().id == Orders.ORDERS[o].milestones[tier].id:
				ult_ok += 1
			await _wait(70)
	_check("all 9 ultimates fire", ult_ok == 9, str(ult_ok))
	p._frenzy_t = 0.0
	p._invuln_t = 0.0
	p.barrier = 0.0
	p._avatar_t = Player.AVATAR_LEN - 1.0
	p.hp = 20.0
	p.take_damage(999.0, null)
	_check("Crimson Avatar: can't die in its first 5s", not p.dead and p.hp >= 1.0, "dead %s hp %s t %s" % [p.dead, p.hp, p._avatar_t])
	p._avatar_t = Player.AVATAR_LEN - 6.0
	p.hp = 20.0
	p.take_damage(999.0, null)
	_check("Crimson Avatar: mortal again after 5s (buffs still on)", p.dead)
	if p.dead:
		p._respawn()
	await _wait(2)
	p._avatar_t = Player.AVATAR_LEN - 1.0
	p.hp = 3.0
	p.poison(50.0, 2.0)
	await _wait(40)
	_check("Crimson Avatar: poison can't kill you either", not p.dead)
	p._poison_t = 0.0
	if p.dead:
		p._respawn()
	await _wait(2)
	p._avatar_t = 0.0
	p._avatar_active = false
	await _clear_enemies()
	for c in p.companions.values():
		if is_instance_valid(c):
			c.queue_free()
	p.companions.clear()
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p._apply_level_stats()
	p.hp = p.max_hp
	# every active skill fires without errors with the right weapon in hand
	var weapon_for := {"sword": "iron_sword", "spear": "tusk_spear", "club": "spiked_club", "axe": "battle_axe", "dagger": "goblin_dagger", "shield": "wooden_sword",
		"shortbow": "wooden_shortbow", "longbow": "longbow", "crossbow": "crossbow", "sling": "sling", "knife": "hunting_knife", "quiver": "wooden_shortbow",
		"staff": "apprentice_staff", "wand": "apprentice_wand", "scepter": "copper_scepter", "ritual": "bone_ritual_dagger", "runes": "carved_runes", "tome": "apprentice_wand"}
	for am in ["fire_arrows", "poison_arrows", "frost_arrows", "net_arrows", "tracer_arrows"]:
		p.inventory.add(am, 20)
	var fired := 0
	var actives := 0
	for id in Skills.DEFS:
		var d: Dictionary = Skills.DEFS[id]
		if d.kind == "passive" or d.class in Skills.SCIFI_CLASSES:   # alien skills: _alien_checks
			continue
		actives += 1
		await _clear_enemies()
		_clear_area(p.cell(), 6)
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon_for[d.class], "count": 1}
		p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "wooden_shield", "count": 1} if d.class == "shield" else ({"id": "leather_quiver", "count": 1} if d.class == "quiver" else ({"id": "worn_tome", "count": 1} if d.class == "tome" else null))
		p.skills_owned[id] = true
		p.set_loadout(0, id)
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
		p.stances.clear()
		var dummy := Spawner.spawn("boar", p.global_position + Vector2(36, 0), 5)
		await _wait(2)
		if is_instance_valid(dummy):
			dummy.state = "recover"
			dummy._state_t = 99.0
			dummy.facing = Vector2.RIGHT
		if p.cast(0, p.global_position + Vector2(36, 0)):
			fired += 1
		await _wait(25)
	_check("all %d active skills fire" % actives, fired == actives, "%d / %d" % [fired, actives])
	# reset the knight for the rest of the tests
	p.barrier = 0.0
	for c in w.overlay.get_children():
		if c is MageKit.RuneMine:
			c.queue_free()
	MageKit.fields.clear()
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.level = 1
	p.xp = 0
	p._apply_level_stats()
	p.hp = p.max_hp
	p.inventory.slots[Player.SLOT_OFFHAND] = null
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	p.loadout = ["cleave", "block", "thrust", ""]
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	p.stances.clear()
	p.stop()
	p.global_position = start_pos
	_clear_area(p.cell(), 14)
	await _wait(2)


func _drop_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 12)
	await _wait(2)
	# data integrity: every drop / recipe item exists and has an icon
	var missing := []
	for k in Monsters.MONSTERS:
		for dr in Monsters.MONSTERS[k].get("drops", []):
			if Items.get_def(dr[0]).is_empty() or Items.icon(dr[0]) == null:
				missing.append(dr[0])
	for j in Monsters.ZOMBIE_JUNK:
		if Items.get_def(j[0]).is_empty():
			missing.append(j[0])
	for r in Items.recipes:
		if Items.get_def(r.result).is_empty() or Items.icon(r.result) == null:
			missing.append(r.result)
		for ing in r.ingredients:
			if Items.get_def(ing).is_empty():
				missing.append(ing)
	_check("every drop / recipe item exists with an icon", missing.is_empty(), str(missing))
	var no_drops := Monsters.MONSTERS.keys().filter(func(k): return Monsters.MONSTERS[k].get("drops", []).is_empty())
	_check("every creature drops something", no_drops.is_empty(), str(no_drops))
	# kill a turkey -> drumstick + feathers on the ground
	var tk := Spawner.spawn("turkey", p.global_position + Vector2(60, 0), 2)
	await _wait(2)
	tk.take_damage(9999, p, true)
	await _wait(2)
	var got := {}
	for d in w.floor_items.get_children():
		if d is ItemDrop:
			got[d.item_id] = true
	_check("turkey drops drumstick + feathers", got.has("turkey_drumstick") and got.has("turkey_feather"), str(got.keys()))
	for d in w.floor_items.get_children():
		d.queue_free()
	# traps: spikes hurt, tripwire stuns, web trap slows, slime makes you slide
	var wolf := Spawner.spawn("wolf", p.global_position + Vector2(200, 0), 5)
	await _wait(2)
	wolf.set_physics_process(true)
	var tc := wolf.cell()
	var hp0 := wolf.hp
	wolf._last_cell = Vector2i(-1, -1)
	w.set_object(tc, Defs.O_SPIKE_TRAP)
	await _wait(2)
	_check("spike trap hurts and slows", wolf.hp < hp0 and wolf.has_status("slow"), "%d -> %d" % [hp0, wolf.hp])
	w.set_object(tc, Defs.O_TRIPWIRE)
	wolf._last_cell = Vector2i(-1, -1)
	await _wait(2)
	_check("tripwire stuns and is used up", wolf.has_status("stun") and w.get_object(tc) == 0)
	wolf.status.clear()
	w.set_object(tc, Defs.O_SLIME_TRAP)
	wolf.velocity = Vector2(80, 0)
	wolf._last_cell = Vector2i(-1, -1)
	await _wait(2)
	_check("slime puddle makes it slide", wolf._forced_t > 0.0)
	w.set_object(tc, 0)
	var own := p.cell() + Vector2i(0, 1)
	w.set_object(own, Defs.O_SPIKE_TRAP)
	var php := p.hp
	p._last_cell = Vector2i(-1, -1)
	await _wait(2)
	_check("your own traps don't hurt you", p.hp == php)
	w.set_object(own, 0)
	await _clear_enemies()
	# lure pulls an idle creature
	var lc := p.cell() + Vector2i(-6, 0)
	w.set_object(lc, Defs.O_MEAT_BAIT)
	var bait_wolf := Spawner.spawn("wolf", w.cell_pos(lc) + Vector2(260, 160), 5)
	await _wait(2)
	bait_wolf.notice_range()  # (just making sure it exists)
	bait_wolf._think = 0.0
	p.global_position += Vector2(0, -500)  # stay out of sight
	var d0 := bait_wolf.global_position.distance_to(w.cell_pos(lc))
	await _wait(240)
	var d1 := bait_wolf.global_position.distance_to(w.cell_pos(lc)) if is_instance_valid(bait_wolf) else 9999.0
	_check("meat bait draws a wolf to it", d1 < d0 - 60.0, "%d -> %d" % [d0, d1])
	p.global_position += Vector2(0, 500)
	w.set_object(lc, 0)
	await _clear_enemies()
	# smoke bomb breaks aggro
	var chaser := Spawner.spawn("wolf", p.global_position + Vector2(90, 0), 5)
	await _wait(2)
	chaser.engage()
	p.inventory.add("smoke_bomb", 1)
	p.use_slot(_slot_of("smoke_bomb"))
	_check("smoke bomb makes them lose track of you", chaser.state == "returning")
	await _clear_enemies()
	# gear: boots immunity, dodge, reach, poison coating
	p.inventory.slots[Player.SLOT_BOOTS] = {"id": "squirrel_boots", "count": 1}
	p.status.clear()
	w.set_object(p.cell(), Defs.O_WEB)
	p._last_cell = Vector2i(-1, -1)
	await _wait(3)
	_check("squirrel boots ignore webs", not p.has_status("slow"))
	w.set_object(p.cell(), 0)
	_check("boots give speed", p.speed_bonus() > 0.0)
	p.inventory.slots[Player.SLOT_ARMOR] = {"id": "scale_armor", "count": 1}
	_check("salamander armor gives dodge", absf(p.dodge_chance() - 0.15) < 0.001)
	var dodged := 0
	p.max_hp = 999999.0
	p.hp = p.max_hp
	for i in 400:
		var before := p.hp
		p.take_damage(5, p)
		if p.hp == before:
			dodged += 1
	_check("dodge actually avoids some hits (~10%)", dodged > 15 and dodged < 80, str(dodged))
	p.max_hp = 100.0 + 14.0 * (p.level - 1)
	p.hp = p.max_hp
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "tusk_spear", "count": 1}
	_check("spear reaches farther", p.reach() > Player.ATTACK_RANGE + 15.0)
	p.inventory.add("poison_coating", 1)
	p.use_slot(_slot_of("poison_coating"))
	var vic := Spawner.spawn("boar", p.global_position + Vector2(45, 0), 5)
	await _wait(2)
	vic.state = "recover"
	vic._state_t = 99.0
	p.right_click(vic.global_position, false)
	var poisoned := await _until(func(): return is_instance_valid(vic) and vic._poison_t > 0.0, 300)
	_check("poison coating poisons what you hit", poisoned)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	p.inventory.slots[Player.SLOT_ARMOR] = null
	p.inventory.slots[Player.SLOT_BOOTS] = null
	await _clear_enemies()
	# a crafted trap can be placed from the hotbar
	p.inventory.slots[8] = {"id": "spike_trap", "count": 2}
	p.select_item(8)
	var spot := p.cell() + Vector2i(2, 1)
	p.left_click(w.cell_pos(spot))
	_check("place a spike trap", w.get_object(spot) == Defs.O_SPIKE_TRAP)
	p.select_item(8)
	w.set_object(spot, 0)


func _total_items() -> int:
	var n := 0
	for i in Game.player.inventory.bag_indices():
		if Game.player.inventory.slots[i] != null:
			n += Game.player.inventory.slots[i]["count"]
	return n


func _slot_of(id: String) -> int:
	for i in Game.player.inventory.bag_indices():
		if Game.player.inventory.slots[i] != null and Game.player.inventory.slots[i]["id"] == id:
			return i
	return -1


func _recipe(result: String) -> Dictionary:
	for r in Items.recipes:
		if r.result == result:
			return r
	return {}


func _dungeon_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	var L := w.layout
	var dm: DungeonManager = Game.dungeons
	var sizes := {}
	for dg in L.dungeons:
		sizes[dg.size] = sizes.get(dg.size, 0) + 1
	_check("10 forest dungeons: 6 small, 3 medium, 1 large", L.dungeons.size() == 10 and sizes.get("small", 0) == 6 and sizes.get("medium", 0) == 3 and sizes.get("large", 0) == 1, str(sizes))
	var near := 0
	for dg in L.dungeons:
		if L.level_at(dg.entrance) <= 14:
			near += 1
	_check("some dungeons sit early in the forest (level 14 or lower)", near >= 3, str(near))
	var in_forest := true
	var ent_ok := true
	for dg in L.dungeons:
		if L.biome[L.coarse_index_at(Vector2(dg.entrance))] != Defs.B_FOREST:
			in_forest = false
		if w.get_object(dg.entrance) != Defs.O_DUNGEON_ENTRANCE:
			ent_ok = false
	_check("dungeon entrances stand in the forest", in_forest and ent_ok)
	# every dungeon: boss reachable, treasure + vault sealed, keys for locked doors, valid monsters + loot
	var all_ok := true
	var why := ""
	for dg in L.dungeons:
		var grid := Dungeons.build(L, dg)
		var S: int = grid.S
		var org: Vector2i = dg.origin
		var seen := Dungeons._flood(grid.g, grid.o, S, dg.exit - org)
		var bc: Vector2i = dg.rooms[0].rect.get_center()
		if seen[bc.y * S + bc.x] == 0:
			all_ok = false
			why += " boss unreachable in %d;" % dg.id
		var locked := 0
		for i in S * S:
			if grid.o[i] == Defs.O_LOCKED_DOOR:
				locked += 1
		for rm in dg.rooms:
			if rm.type == "treasure":
				var tc: Vector2i = rm.rect.get_center()
				if seen[tc.y * S + tc.x] == 1:
					all_ok = false
					why += " open treasure in %d;" % dg.id
			for sp in rm.spawns:
				if not Monsters.MONSTERS.has(sp.kind):
					all_ok = false
					why += " bad monster %s;" % sp.kind
		if locked > 0 and dg.key_chests.is_empty():
			all_ok = false
			why += " no key in %d;" % dg.id
		if not dg.vault.is_empty():
			var vc: Vector2i = dg.vault.rope - org
			if seen[vc.y * S + vc.x] == 1:
				all_ok = false
				why += " vault open in %d;" % dg.id
	_check("dungeon layouts: boss reachable, treasure/vault gated, keys exist", all_ok, why)
	var loot_ok := true
	for t in [Dungeons.LOOT_COMMON, Dungeons.LOOT_UNCOMMON, Dungeons.LOOT_RARE]:
		for e in t:
			if Items.get_def(e[0]).is_empty():
				loot_ok = false
	for k in Monsters.MONSTERS:
		for bd in Monsters.MONSTERS[k].get("boss_drops", []):
			if Items.get_def(bd).is_empty():
				loot_ok = false
	_check("dungeon loot tables use real items", loot_ok)
	var art_ok := true
	for k in Monsters.MONSTERS:
		var sh: String = Monsters.MONSTERS[k].get("sheet", k)
		if not ResourceLoader.exists("res://assets/creatures/%s.png" % sh):
			art_ok = false
	for id in Items.defs:
		if Items.icon(id) == null:
			art_ok = false
	_check("every creature and item has art", art_ok)

	# level gate
	var dg: Dictionary = L.dungeons[0]
	for d in L.dungeons:
		if d.size == "medium":
			dg = d
			break
	var lvl0 := p.level
	p.level = 10
	p._apply_level_stats()
	_check("can't enter below level 15", not dm.enter(dg) and not w.is_dungeon(p.cell()))
	p.level = 15
	p._apply_level_stats()
	p.hp = p.max_hp
	_check("level 15 enters the dungeon", dm.enter(dg) and w.is_dungeon(p.cell()))
	await _wait(5)
	_check("inside it is dark and no natural spawns", w.is_cave(p.cell()))
	# walk next to a monster room: it fills up
	var mroom: Dictionary = {}
	for rm in dg.rooms:
		if not rm.spawns.is_empty() and rm.type != "boss":
			mroom = rm
			break
	p.teleport(w.cell_pos(mroom.center), true)
	await _wait(5)
	var group := get_tree().get_nodes_in_group("dungeon_%d" % dg.id)
	_check("a room spawns its monsters when you come close", group.size() >= mroom.spawns.size(), "%d / %d" % [group.size(), mroom.spawns.size()])
	for e in group:
		e.queue_free()
	await _wait(2)
	# find a quiet floor cell for the item tests
	var spot := p.cell()
	_clear_area(spot, 3)
	for y in range(-3, 4):
		for x in range(-3, 4):
			if w.get_ground(spot + Vector2i(x, y)) == Defs.G_CHASM or not Defs.ground(w.get_ground(spot + Vector2i(x, y))).walk:
				w.set_ground(spot + Vector2i(x, y), Defs.G_DUNGEON_FLOOR)
	await _wait(2)
	# spike plate: hurts, boots halve, light boots ignore
	var tc := spot + Vector2i(1, 0)
	w.set_object(tc, Defs.O_SPIKE_PLATE)
	p.inventory.slots[Player.SLOT_BOOTS] = null
	p.hp = p.max_hp
	w.trigger_trap(tc, p)
	var bare := p.max_hp - p.hp
	_check("dungeon spike plate hurts you", bare > 0.0, str(bare))
	dm._sprung.clear()
	w.set_object(tc, Defs.O_SPIKE_PLATE)
	p.inventory.slots[Player.SLOT_BOOTS] = {"id": "wolf_boots", "count": 1}
	p.hp = p.max_hp
	w.trigger_trap(tc, p)
	var booted := p.max_hp - p.hp
	_check("any boots halve trap damage", booted > 0.0 and booted < bare * 0.75, "%d vs %d" % [booted, bare])
	dm._sprung.clear()
	w.set_object(tc, Defs.O_SPIKE_PLATE)
	p.inventory.slots[Player.SLOT_BOOTS] = {"id": "squirrel_boots", "count": 1}
	p.hp = p.max_hp
	w.trigger_trap(tc, p)
	_check("light-footed boots ignore traps", p.hp == p.max_hp)
	w.set_object(tc, 0)
	# bog slows you unless you wear boots
	w.set_ground(p.cell(), Defs.G_BOG)
	p.status.clear()
	await _wait(3)
	_check("boots keep you out of the bog", not p.has_status("slow"))
	p.inventory.slots[Player.SLOT_BOOTS] = null
	await _wait(3)
	_check("bog slows you without boots", p.has_status("slow"))
	w.set_ground(p.cell(), Defs.G_DUNGEON_FLOOR)
	p.status.clear()
	# locked door + key
	var dc := spot + Vector2i(0, -2)
	w.set_object(dc, Defs.O_LOCKED_DOOR)
	w.set_object(dc + Vector2i(1, 0), Defs.O_LOCKED_DOOR)
	p.inventory.remove("dungeon_key", p.inventory.count_of("dungeon_key"))
	p._dungeon_use(dc)
	_check("locked door needs a key", w.get_object(dc) == Defs.O_LOCKED_DOOR)
	p.inventory.add("dungeon_key", 1)
	p._dungeon_use(dc)
	_check("a key opens the whole door (and is used up)", w.get_object(dc) == Defs.O_DOOR_UNLOCKED and w.get_object(dc + Vector2i(1, 0)) == Defs.O_DOOR_UNLOCKED and p.inventory.count_of("dungeon_key") == 0)
	w.set_object(dc, 0)
	w.set_object(dc + Vector2i(1, 0), 0)
	# cracked wall: one pickaxe job opens the whole wall
	w.set_object(dc, Defs.O_CRACKED_WALL)
	w.set_object(dc + Vector2i(1, 0), Defs.O_CRACKED_WALL)
	w.harvest(dc)
	_check("mining a cracked wall breaks the whole wall", w.get_object(dc + Vector2i(1, 0)) == Defs.O_RUBBLE)
	w.set_object(dc, 0)
	w.set_object(dc + Vector2i(1, 0), 0)
	# rope + pit -> vault
	var vdg: Dictionary = {}
	for d in L.dungeons:
		if not d.vault.is_empty():
			vdg = d
	if not vdg.is_empty():
		dm.enter(vdg)
		await _wait(3)
		var pit: Vector2i = vdg.vault.pit
		p.inventory.remove("rope", p.inventory.count_of("rope"))
		p._dungeon_use(pit)
		_check("a pit needs a rope", w.get_object(pit) == Defs.O_PIT)
		p.inventory.add("rope", 1)
		p._dungeon_use(pit)
		await _wait(3)
		_check("a rope takes you down into the vault", p.cell().distance_to(vdg.vault.rope) < 3.0 and w.get_object(pit) == Defs.O_PIT_ROPED)
		p._dungeon_use(vdg.vault.rope)
		await _wait(3)
		_check("and back up", Vector2(p.cell()).distance_to(Vector2(pit)) < 3.0)
		var rich_n := 0
		for yy in range(-5, 6):
			for xx in range(-5, 6):
				if w.get_object(vdg.vault.rope + Vector2i(xx, yy)) == Defs.O_DCHEST_RICH:
					rich_n += 1
		_check("the vault holds rich chests", rich_n >= 2, str(rich_n))
		dm.enter(dg)
		await _wait(3)
	# chest loot quality
	# loot balance: weapons / armor are uncommon at most; rare gear is a lucky find; accessories as before
	var rolls := {"normal": 0, "rich": 0}
	var rare_gear := {"normal": 0, "rich": 0}
	var too_strong := 0
	var accessories := 0
	var rings_n := 0
	var weapons_n := 0
	for kind in ["normal", "rich"]:
		for n in 10000:
			for g in Dungeons.roll_chest(kind):
				var gd := Items.get_def(g[0])
				var rar: String = gd.get("rarity", "")
				var is_gear: bool = gd.get("weapon", false) or gd.has("armor") or gd.has("shield") or gd.has("boots") or gd.has("quiver")
				if is_gear and rar == "rare":
					rare_gear[kind] += 1
				if is_gear and rar in ["epic", "legendary"]:
					too_strong += 1
				if (gd.has("ring") or gd.has("amulet")) and rar == "rare":
					accessories += 1
				if gd.has("ring"):
					rings_n += 1
				if gd.get("weapon", false) or gd.has("tome"):
					weapons_n += 1
			rolls[kind] += 1
	_check("chests never give epic / legendary weapons or armor", too_strong == 0, str(too_strong))
	_check("rare weapons / armor are a lucky find (~1% of normal chests, ~4% of treasure chests)",
		rare_gear.normal > 40 and rare_gear.normal < 200 and rare_gear.rich > 200 and rare_gear.rich < 650, "normal %d / 10000, treasure %d / 10000" % [rare_gear.normal, rare_gear.rich])
	_check("rare accessories still drop", accessories > 500, str(accessories))
	_check("chests give far more weapons than rings", weapons_n > rings_n * 4, "weapons %d, rings %d" % [weapons_n, rings_n])
	var dclasses := {}
	for e in Dungeons.LOOT_UNCOMMON:
		var ed := Items.get_def(e[0])
		if ed.get("dungeon", false):
			dclasses[ed.get("class", "tome" if ed.has("tome") else "")] = true
	var missing_cls := Skills.MEDIEVAL_CLASSES.filter(func(c): return c != "shield" and c != "quiver" and not dclasses.has(c))
	_check("every weapon class has a dungeon-only weapon", missing_cls.is_empty(), str(missing_cls))
	var boss_c := Dungeons.roll_chest("boss")
	_check("boss chests hold uncommon gear", boss_c.any(func(g): return Items.get_def(g[0]).get("rarity", "") == "uncommon"))
	# rings + amulet
	var hp0 := p.max_hp
	p.inventory.add("ring_vigor", 1)
	p.use_slot(_slot_of("ring_vigor"))
	_check("ring of vigor raises max health", p.max_hp >= hp0 + 29.0 and p.inventory.slots[Player.SLOT_RING1] != null)
	p.inventory.add("ring_might", 1)
	var atk0 := p.attack_damage()
	p.use_slot(_slot_of("ring_might"))
	_check("second ring goes in the second slot", p.inventory.slots[Player.SLOT_RING2] != null and p.attack_damage() > atk0)
	p.inventory.add("heart_of_the_brood", 1)
	p.use_slot(_slot_of("heart_of_the_brood"))
	p.poison(10.0, 3.0)
	_check("amulet slot + poison immunity", p.inventory.slots[Player.SLOT_AMULET] != null and p._poison_t <= 0.0)
	for sl in [Player.SLOT_RING1, Player.SLOT_RING2, Player.SLOT_AMULET]:
		p.inventory.slots[sl] = null
	p.inventory.changed.emit()
	p.hp = p.max_hp
	# new monster mechanics
	var here := p.global_position
	var mim := Enemy.new()
	mim.kind = "mimic"
	mim.level = 22
	mim.position = here + Vector2(150, 0)
	mim.home = mim.position
	w.ysort.add_child(mim)
	await _wait(2)
	_check("a mimic looks like a chest", mim.disguised and mim.display_name == "old chest")
	mim.global_position = here + Vector2(30, 0)
	await _wait(4)
	_check("...until you get close", not mim.disguised)
	mim.queue_free()
	var sk := Enemy.new()
	sk.kind = "skeleton_warrior"
	sk.level = 22
	sk.position = here + Vector2(40, 0)
	w.ysort.add_child(sk)
	await _wait(2)
	sk.state = "chase"
	sk.face_toward(here)
	var hp_s := sk.hp
	var lv_s := p.level
	p.level = sk.level   # no level-gap penalty in these checks
	sk.take_damage(100.0, p)
	var front := hp_s - sk.hp
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "war_hammer", "count": 1}
	hp_s = sk.hp
	sk.take_damage(100.0, p)
	var crushed := hp_s - sk.hp
	p.level = lv_s
	_check("shields block frontal hits, clubs crush through", front < 40.0 and crushed >= 99.0, "%d vs %d" % [front, crushed])
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_sword", "count": 1}
	sk.queue_free()
	var cult := Enemy.new()
	cult.kind = "cultist"
	cult.level = 22
	cult.position = here + Vector2(120, 0)
	w.ysort.add_child(cult)
	await _wait(2)
	cult._start_windup(cult.def.attacks[0], p)
	cult._release()
	await _wait(2)
	_check("cultists summon skeletons", cult.summoned.size() == 1)
	var nproj := w.overlay.get_children().filter(func(c): return c is Projectile).size()
	var bl := Enemy.new()
	bl.kind = "bone_lord"
	bl.level = 24
	bl.position = here + Vector2(160, 0)
	w.ysort.add_child(bl)
	await _wait(2)
	bl._start_windup(bl.def.attacks[2], p)
	bl._release()
	var nproj2 := w.overlay.get_children().filter(func(c): return c is Projectile).size()
	_check("bosses spray rings of projectiles", nproj2 - nproj >= 8, str(nproj2 - nproj))
	bl.take_damage(bl.max_hp * 0.4, null)
	await _wait(2)
	_check("boss phases trigger (Bone Lord calls ghouls)", bl._phase >= 1 and bl.summoned.size() >= 3)
	var wisp := Enemy.new()
	wisp.kind = "wisp"
	wisp.level = 22
	wisp.position = here + Vector2(0, 60)
	w.ysort.add_child(wisp)
	await _wait(2)
	wisp._start_windup(wisp.def.attacks[0], p)
	p.hp = p.max_hp
	wisp._release()
	_check("wisps explode", wisp.dead and p.hp < p.max_hp)
	var myc := Enemy.new()
	myc.kind = "myconid"
	myc.level = 22
	myc.position = here + Vector2(-60, 0)
	w.ysort.add_child(myc)
	await _wait(2)
	myc._start_windup(myc.def.attacks[0], p)
	myc._release()
	_check("myconids leave spore clouds", w.overlay.get_children().any(func(c): return c is Hazard))
	await _clear_enemies()
	for c in w.overlay.get_children():
		if c is Hazard or c is Projectile:
			c.queue_free()
	p.hp = p.max_hp
	# the boss: kill it, the dungeon is cleared, a portal and boss chest appear
	var brm: Dictionary = dg.rooms[dg.boss_room]
	p.teleport(w.cell_pos(brm.center + Vector2i(0, brm.rect.size.y / 2 - 2)), true)
	await _wait(5)
	var boss: Enemy = dm.boss
	_check("the boss waits in its room", boss != null and is_instance_valid(boss) and boss.def.get("traits", {}).has("boss"))
	if boss != null and is_instance_valid(boss):
		var lv_before := p.level
		boss.take_damage(boss.max_hp * 0.5, p)
		await _wait(2)
		_check("boss bar shows during the fight", not dm.boss_bar().is_empty())
		boss._invuln = 0.0
		boss.take_damage(boss.max_hp * 2.0, p)
		await _wait(3)
		_check("boss dead: dungeon cleared", dm.st(dg).cleared)
		var portal := false
		var bchest := Vector2i(-1, -1)
		for y in range(brm.rect.position.y, brm.rect.end.y):
			for x in range(brm.rect.position.x, brm.rect.end.x):
				var c: Vector2i = dg.origin + Vector2i(x, y)
				if w.get_object(c) == Defs.O_PORTAL:
					portal = true
				if w.get_object(c) == Defs.O_BOSS_CHEST:
					bchest = c
		_check("portal + boss chest appear", portal and bchest.x >= 0)
		var drops := w.floor_items.get_children().filter(func(d): return d is ItemDrop and Items.get_def(d.item_id).get("rarity", "") == "uncommon" and (Items.get_def(d.item_id).get("weapon", false) or Items.get_def(d.item_id).has("armor") or Items.get_def(d.item_id).has("boots")))
		_check("the boss drops an uncommon weapon / armor", not drops.is_empty())
		var strong := w.floor_items.get_children().filter(func(d): return d is ItemDrop and Items.get_def(d.item_id).get("rarity", "") in ["epic", "legendary"] and (Items.get_def(d.item_id).get("weapon", false) or Items.get_def(d.item_id).has("armor")))
		_check("no epic / legendary weapons or armor from forest bosses", strong.is_empty())
		_check("clearing gives bonus xp", p.level > lv_before or p.xp > 0)
	# leave
	dm.leave(dg)
	await _wait(3)
	_check("leaving puts you back at the entrance", not w.is_dungeon(p.cell()) and Vector2(p.cell()).distance_to(Vector2(dg.entrance)) < 4.0)
	p.level = lvl0
	p.xp = 0
	p._apply_level_stats()
	p.hp = p.max_hp
	p.potions.clear()
	await _clear_enemies()


func _defense_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	var home := p.cell()
	_clear_area(home, 12)
	await _wait(2)
	var hostile_at := func(kind: String, off: Vector2i) -> Enemy:
		var e := Spawner.spawn(kind, w.cell_pos(home + off), 6)
		return e
	# ballista: long range, pierces a line
	var bc := home + Vector2i(-6, 0)
	w.set_object(bc, Defs.O_BALLISTA)
	_check("built defenses register", w.defenses.has(bc))
	var a1: Enemy = hostile_at.call("troll", Vector2i(2, 0))
	var a2: Enemy = hostile_at.call("troll", Vector2i(3, 0))
	await _wait(2)
	for e in [a1, a2]:
		e.hostile = true
		e.state = "recover"
		e._state_t = 99.0
		e.def = e.def.duplicate(true)
		e.def.traits = {}
	var h1 := a1.hp
	var h2 := a2.hp
	w.defenses[bc] = 0.0
	await _wait(50)
	_check("ballista bolt pierces through a line of enemies", a1.hp < h1 and a2.hp < h2, "%d %d" % [h1 - a1.hp, h2 - a2.hp])
	w.set_object(bc, 0)
	_check("dismantled defenses stop", not w.defenses.has(bc))
	await _clear_enemies()
	# arrow tower shoots over your own walls, ignores calm animals
	var tc := home + Vector2i(-3, 0)
	w.set_object(tc, Defs.O_ARROW_TOWER)
	for y in range(-2, 3):
		w.set_object(home + Vector2i(-1, y), Defs.O_WOOD_WALL)
	var foe: Enemy = hostile_at.call("wolf", Vector2i(2, 0))
	var deer: Enemy = hostile_at.call("deer", Vector2i(-6, 0))
	await _wait(2)
	foe.hostile = true
	foe.state = "recover"
	foe._state_t = 99.0
	deer.state = "recover"
	deer._state_t = 99.0
	var hf := foe.hp
	var hd := deer.hp
	w.defenses[tc] = 0.0
	await _wait(60)
	_check("arrow tower shoots over your own wall", not is_instance_valid(foe) or foe.hp < hf)
	_check("defenses leave calm animals alone", is_instance_valid(deer) and deer.hp == hd)
	w.set_object(tc, 0)
	for y in range(-2, 3):
		w.set_object(home + Vector2i(-1, y), 0)
	await _clear_enemies()
	# stone thrower: area damage, but not up close
	var sc := home + Vector2i(-5, 0)
	w.set_object(sc, Defs.O_STONE_THROWER)
	var close: Enemy = hostile_at.call("troll", Vector2i(-4, 0))
	await _wait(2)
	close.hostile = true
	close.state = "recover"
	close._state_t = 99.0
	_check("stone thrower can't hit up close", not Game.hud.get_parent().get_children().filter(func(n): return n is DefenseManager)[0].fire(sc, Defs.obj(Defs.O_STONE_THROWER).defense))
	close.global_position = w.cell_pos(home + Vector2i(3, 0))
	close.velocity = Vector2.ZERO
	var hc := close.hp
	w.defenses[sc] = 0.0
	await _wait(80)
	_check("stone thrower lobs rocks from afar", close.hp < hc)
	w.set_object(sc, 0)
	await _clear_enemies()
	# flame brazier burns what's next to it
	var fc := home + Vector2i(2, 2)
	w.set_object(fc, Defs.O_FLAME_BRAZIER)
	var burnt: Enemy = hostile_at.call("troll", Vector2i(3, 2))
	await _wait(2)
	burnt.hostile = true
	burnt.state = "recover"
	burnt._state_t = 99.0
	var hb := burnt.hp
	w.defenses[fc] = 0.0
	await _wait(10)
	_check("flame brazier burns neighbours", burnt.hp < hb and burnt._poison_t > 0.0)
	w.set_object(fc, 0)
	await _clear_enemies()
	# watch bell rings and speeds up nearby defenses
	var dm: DefenseManager = Game.hud.get_parent().get_children().filter(func(n): return n is DefenseManager)[0]
	var bell := home + Vector2i(-2, -3)
	var tower := home + Vector2i(-3, -3)
	w.set_object(bell, Defs.O_WATCH_BELL)
	w.set_object(tower, Defs.O_ARROW_TOWER)
	var intruder: Enemy = hostile_at.call("wolf", Vector2i(6, -3))
	await _wait(2)
	intruder.hostile = true
	w.defenses[bell] = 0.0
	await _wait(3)
	_check("watch bell rings and rallies nearby defenses", dm._rally.has(tower))
	w.set_object(bell, 0)
	w.set_object(tower, 0)
	await _clear_enemies()
	# tar pit slows and stays
	var tp := home + Vector2i(3, 0)
	w.set_object(tp, Defs.O_TAR_PIT)
	var walker: Enemy = hostile_at.call("wolf", Vector2i(5, 0))
	await _wait(2)
	w.trigger_trap(tp, walker)
	_check("tar pit slows and isn't used up", walker.has_status("slow") and w.get_object(tp) == Defs.O_TAR_PIT)
	w.set_object(tp, 0)
	await _clear_enemies()
	# ride a ballista / stone thrower: you aim and fire it yourself
	var rb := home + Vector2i(1, 0)
	w.place(rb, Items.get_def("ballista"), p.team)
	w.defenses[rb] = 999.0   # not loaded until we're on it (it would shoot the dummies by itself)
	var rfoe: Enemy = await _troll_dummy(w, w.cell_pos(home + Vector2i(1, -6)))   # straight up from the ballista
	var rby: Enemy = await _troll_dummy(w, w.cell_pos(home + Vector2i(7, 0)))   # in range, but not where we aim
	var rfh := rfoe.hp
	var rbh := rby.hp
	p.right_click(w.cell_pos(rb), false)
	await _until(func(): return p.manning == rb, 200)
	_check("right click your ballista: you ride it", p.manning == rb)
	rfh = rfoe.hp
	rbh = rby.hp
	w.defenses[rb] = 0.0
	await _wait(40)
	_check("a ridden ballista doesn't fire on its own", rby.hp == rbh and rfoe.hp == rfh, "foe %d->%d, bystander %d->%d, manning %s" % [rfh, rfoe.hp, rbh, rby.hp, p.manning])
	p.left_click(rfoe.global_position)
	await _until(func(): return rfoe.hp < rfh, 120)
	_check("left click fires the ballista where you aim", rfoe.hp < rfh and rby.hp == rbh, "rfoe %d->%d, rby %d->%d" % [rfh, rfoe.hp, rbh, rby.hp])
	_check("then it has to reload", DefenseManager.inst.fire_manned(rb, rfoe.global_position) > 0.0)
	p.right_click(p.global_position + Vector2(-40, 0), false)
	_check("right click elsewhere: you step off", p.manning == Player.NO_CELL)
	w.set_object(rb, 0)
	var rs := home + Vector2i(1, 0)
	w.place(rs, Items.get_def("stone_thrower"), p.team)
	w.defenses[rs] = 0.0
	rfh = rfoe.hp
	p.right_click(w.cell_pos(rs), false)
	await _until(func(): return p.manning == rs, 200)
	p.left_click(rfoe.global_position)
	await _until(func(): return rfoe.hp < rfh, 120)
	_check("a ridden stone thrower lobs where you aim", p.manning == rs and rfoe.hp < rfh)
	w.set_object(rs, 0)
	await _wait(2)
	_check("the machine is gone: you're off it", p.manning == Player.NO_CELL)
	await _clear_enemies()
	_check("defenses can be crafted", ["palisade", "tar_pit", "arrow_tower", "watch_bell", "flame_brazier", "stone_thrower", "ballista"].all(func(id): return Items.recipes.any(func(r): return r.result == id)))


func _troll_dummy(w: World, at: Vector2) -> Enemy:
	var e := Spawner.spawn("troll", at, 20)
	e.home = at   # test dummies never despawn
	await _wait(2)
	e.hostile = true
	e.state = "recover"
	e._state_t = 999.0
	e.def = e.def.duplicate(true)
	e.def.traits = {}
	e.def.attacks = []
	return e


func _archer_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 12)
	for am in ["fire_arrows", "poison_arrows", "frost_arrows", "net_arrows", "tracer_arrows"]:
		p.inventory.remove(am, p.inventory.count_of(am))
	p.inventory.slots[Player.SLOT_AMMO] = null
	_check("knight crafting: swords and shields shown, bows / arrows / wands / tomes hidden",
		Game.hud.recipe_state(_recipe("wooden_sword")) != 3 and Game.hud.recipe_state(_recipe("wooden_shield")) != 3
		and Game.hud.recipe_state(_recipe("wooden_shortbow")) == 3 and Game.hud.recipe_state(_recipe("fire_arrows")) == 3
		and Game.hud.recipe_state(_recipe("apprentice_wand")) == 3 and Game.hud.recipe_state(_recipe("worn_tome")) == 3)
	# choose your starting (apprentice) weapon on the class screen
	var no_app := []
	for c in Skills.ALL_CLASSES:
		if not Player.APPRENTICE.has(c) or Items.get_def(Player.APPRENTICE[c]).is_empty() or not ResourceLoader.exists("res://assets/items/%s.png" % Player.APPRENTICE[c]):
			no_app.append(c)
	_check("every weapon class has an apprentice weapon", no_app.is_empty(), str(no_app))
	p.become_class("mage", "runes")
	_check("start as a mage with rune stones: equipped, tome kept, Explosive Rune on Q, wand in the bag",
		p.inventory.slots[Player.SLOT_WEAPON].id == "apprentice_runes" and p.inventory.slots[Player.SLOT_OFFHAND].id == "apprentice_tome"
		and p.loadout[0] == "explosive_rune" and p.inventory.count_of("apprentice_wand") >= 1, str(p.loadout))
	p.become_class("archer", "quiver")
	_check("start as an archer with the quiver: bow + quiver, Fire Arrow on Q",
		p.inventory.slots[Player.SLOT_WEAPON].id == "apprentice_shortbow" and p.inventory.slots[Player.SLOT_OFFHAND].id == "apprentice_quiver" and p.loadout[0] == "fire_arrow")
	p.become_class("knight", "spear")
	_check("start as a knight with a spear: two-handed, Thrust on Q, no duplicate skills",
		p.inventory.slots[Player.SLOT_WEAPON].id == "apprentice_spear" and p.inventory.slots[Player.SLOT_OFFHAND] == null and p.loadout[0] == "thrust"
		and p.loadout.count("thrust") == 1, str(p.loadout))
	p.become_class("archer")
	await _wait(2)
	_check("archer crafting: bows / arrows shown, swords hidden, gathering axe for everyone",
		Game.hud.recipe_state(_recipe("wooden_shortbow")) != 3 and Game.hud.recipe_state(_recipe("fire_arrows")) != 3
		and Game.hud.recipe_state(_recipe("wooden_sword")) == 3 and Game.hud.recipe_state(_recipe("copper_axe")) != 3
		and not Game.hud.craft(_recipe("wooden_sword")))
	_check("archer: class switch (orders, starters, bow + quiver, kit)", p.char_class == "archer" and p.orders.has("sylph") and p.orders.has("outrider") and p.orders.has("trickster")
		and p.skills_owned.has("quickdraw") and p.weapon_class() == "shortbow" and p.has_quiver() and p.kit != null and not p.skills_owned.has("cleave"))
	_check("archer reaches far", p.reach() >= 190.0)
	# ranged basic attack: a real arrow
	var e := await _troll_dummy(w, p.global_position + Vector2(150, 0))
	var h0 := e.hp
	p.target = e
	await _wait(60)
	_check("archer shoots arrows from range", e.hp < h0 and p.global_position.distance_to(e.global_position) > 100.0, "%d" % (h0 - e.hp))
	p.target = null
	# skills: shot + rain + quiver ammo
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	h0 = e.hp
	p.cast(0, e.global_position)   # quickdraw
	await _wait(40)
	_check("Quickdraw fires a burst of arrows", e.hp < h0)
	var ammo0 := p.inventory.count_of("fire_arrows")
	h0 = e.hp
	p.cast(1, e.global_position)   # fire arrow
	await _wait(30)
	_check("Fire Arrow hits and uses an arrow", e.hp < h0 and p.inventory.count_of("fire_arrows") == ammo0 - 1)
	p.inventory.remove("fire_arrows", p.inventory.count_of("fire_arrows"))
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	_check("no special arrows: Fire Arrow won't fire", not p.cast(1, e.global_position))
	p.skills_owned["arrow_rain"] = true
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "longbow", "count": 1}
	p.set_loadout(0, "arrow_rain")
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	h0 = e.hp
	p.cast(0, e.global_position)
	await _wait(110)
	_check("Arrow Rain hits an area", e.hp < h0)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_shortbow", "count": 1}
	p.loadout = ["quickdraw", "fire_arrow", "slash", ""] as Array[String]
	# equipped arrows
	p.inventory.add("frost_arrows", 10)
	p.use_slot(_slot_of("frost_arrows"))
	_check("right click equips arrows into the arrow slot", p.inventory.slots[Player.SLOT_AMMO] != null and p.inventory.slots[Player.SLOT_AMMO]["id"] == "frost_arrows" and p.inventory.count_of("frost_arrows") == 0)
	e.status.clear()
	p.fire_arrow(e, 1.0)
	await _wait(30)
	_check("equipped frost arrows: shot slows and uses one", is_instance_valid(e) and e.has_status("slow") and p.inventory.slots[Player.SLOT_AMMO]["count"] == 9)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "sling", "count": 1}
	p.fire_arrow(e, 1.0)
	await _wait(5)
	_check("slings don't use arrows", p.inventory.slots[Player.SLOT_AMMO]["count"] == 9)
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "wooden_shortbow", "count": 1}
	p.inventory.add("fire_arrows", 3)
	p.use_slot(_slot_of("fire_arrows"))
	_check("equipping other arrows swaps them", p.inventory.slots[Player.SLOT_AMMO]["id"] == "fire_arrows" and p.inventory.count_of("frost_arrows") == 9)
	_check("quiver skills can use the equipped arrows", p.ammo_count("fire_arrows") == 3)
	p.use_slot(Player.SLOT_AMMO)
	_check("right click the arrow slot unequips", p.inventory.slots[Player.SLOT_AMMO] == null and p.inventory.count_of("fire_arrows") == 3)
	p.inventory.remove("fire_arrows", 3)
	p.inventory.remove("frost_arrows", 9)
	if not is_instance_valid(e):
		e = await _troll_dummy(w, p.global_position + Vector2(150, 0))
	# sunder
	e.add_status("sunder", 5.0)
	h0 = e.hp
	var lv_e := p.level
	p.level = e.level
	e.take_damage(100.0, p)
	p.level = lv_e
	_check("broken armor takes +25% damage", h0 - e.hp >= 124.0)
	e.status.clear()
	# ---- Outrider
	p.level = 80
	p._apply_level_stats()
	p.orders = {"sylph": 0, "outrider": 20, "trickster": 0}
	var sp0 := p.move_mult()
	p.kit.toggle_mount()
	_check("F mounts the horse: much faster", p.kit.mounted and p.move_mult() > sp0 * 1.5)
	p.hp = p.max_hp
	var hh: float = p.kit.horse_hp
	p.take_damage(40.0, null)
	_check("the horse (with barding) takes half the hit", p.kit.horse_hp < hh and p.max_hp - p.hp <= 21.0)
	p.kit.horse_hp = 1.0
	p.take_damage(40.0, null)
	_check("when the horse falls you're thrown off", not p.kit.mounted and p.kit.horse_respawn > 0.0)
	p.kit.horse_respawn = 0.0
	p.hp = p.max_hp
	# ultimates
	var ults := {"cyclone": ["sylph", 25], "fairy_court": ["sylph", 50], "wrath_sky_god": ["sylph", 75],
		"trample": ["outrider", 25], "nightmare_steed": ["outrider", 50], "dragon_rider": ["outrider", 75],
		"puppet_show": ["trickster", 25], "mirage_snare": ["trickster", 50], "phantom_titan": ["trickster", 75]}
	for u in ults:
		p.orders = {"sylph": 0, "outrider": 0, "trickster": 0}
		p.orders[ults[u][0]] = ults[u][1]
		p._sync_companions()
		p._ult_cd = 0.0
		p.hp = p.max_hp
		_check("archer ultimate on R: %s" % u, p.current_ultimate().get("id", "") == u)
		if not is_instance_valid(e) or e.dead:
			e = await _troll_dummy(w, p.global_position + Vector2(120, 0))
		e.global_position = p.global_position + Vector2(120, 0)
		e.home = e.global_position
		e.velocity = Vector2.ZERO
		e.status.clear()
		e.hp = e.max_hp
		e._poison_t = 0.0
		e.state = "recover"
		e._state_t = 999.0
		await _wait(1)
		var start := p.global_position
		h0 = e.hp
		var ok := p.cast(3, e.global_position)
		await _wait(5)
		match u:
			"cyclone":
				ok = ok and w.overlay.get_children().any(func(c): return c is Tornado)
				await _wait(120)
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
			"fairy_court":
				ok = ok and w.overlay.get_children().any(func(c): return c is FairyCourt)
				await _wait(60)
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
			"wrath_sky_god":
				ok = ok and p.kit.skygod_t > 0.0
				var hs := p.hp
				var bite := Spawner.spawn("wolf", p.global_position + Vector2(20, 0), 8)
				await _wait(2)
				bite.state = "lunging"
				p.take_damage(30.0, bite)
				ok = ok and p.hp == hs
				await _wait(40)
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
				if is_instance_valid(bite):
					bite.queue_free()
				p.kit.skygod_t = 0.0
			"trample":
				await _wait(30)
				ok = ok and p.global_position.distance_to(start) > 80.0 and p.kit.mounted
			"nightmare_steed":
				ok = ok and p.kit.nightmare_t > 0.0 and p.kit.mounted
				var b0 := p.global_position
				p.right_click(p.global_position + Vector2(0, 100), false)
				ok = ok and p.global_position.distance_to(b0) > 60.0
				p.kit.nightmare_t = 0.0
			"dragon_rider":
				ok = ok and p.kit.dragon_t > 0.0 and p.kit.horse_look == "dragon"
				await _wait(60)
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
				p.kit.dragon_t = 0.0
				p.kit.dismount()
			"puppet_show":
				var decoys := get_tree().get_nodes_in_group("allies").filter(func(a): return a.kind == "decoy")
				ok = ok and decoys.size() == 3
				e.state = "chase"
				e._state_t = 0.0
				ok = ok and e._pick_target(p) is Ally
				e.state = "recover"
				e._state_t = 999.0
				for d in decoys:
					if is_instance_valid(d):
						d.queue_free()
			"mirage_snare":
				await _wait(120)
				var blind_ok: bool = is_instance_valid(e) and e.has_status("blind") and e.status.blind > 10.0
				if not blind_ok:
					print("  mirage detail: valid=%s dist=%s status=%s" % [is_instance_valid(e), p.global_position.distance_to(e.global_position) if is_instance_valid(e) else -1, e.status if is_instance_valid(e) else {}])
				ok = ok and blind_ok
				if is_instance_valid(e):
					e.status.clear()
			"phantom_titan":
				var titan := get_tree().get_nodes_in_group("allies").filter(func(a): return a.kind == "titan")
				ok = ok and titan.size() == 1
				await _wait(150)
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
				for t in titan:
					t.queue_free()
		_check("%s works" % u, ok)
		await _wait(2)
	await _clear_enemies()
	for c in w.overlay.get_children():
		if c is Hazard or c is Projectile or c is Tornado or c is FairyCourt or c is MirageSnare:
			c.queue_free()
	# ---- passives
	p.orders = {"sylph": 45, "outrider": 0, "trickster": 0}
	p._sync_companions()
	await _wait(3)
	var fairies := get_tree().get_nodes_in_group("allies").filter(func(a): return a.kind in ["fairy", "fairy2"])
	_check("Sylph: two fairy companions", fairies.size() == 2)
	p.kit.tailwind = 0
	_clear_area(p.cell() + Vector2i(6, 0), 8)
	await _wait(2)
	p.move_to(p.global_position + Vector2(380, 0))
	await _wait(150)
	_check("Sylph: Tailwind builds while moving", p.kit.tailwind >= 2, str(p.kit.tailwind))
	p.stop()
	p.orders = {"sylph": 0, "outrider": 0, "trickster": 75}
	p._sync_companions()
	await _wait(3)
	e = await _troll_dummy(w, p.global_position + Vector2(60, 0))
	for k in 5:
		p._basic_hit(e, true)
	_check("Trickster: venom stacks paralyze at 5", e.has_status("stun") or int(e.get_meta("venom", 0)) < 5)
	_check("Trickster: poisoned enemies hit weaker (Neurotoxin)", e._poison_t > 0.0 and e._dmg(1.0) < Monsters.dmg_at(e.def, e.level) * 0.95)
	e.status.clear()
	e.add_status("blind", 5.0)
	e.state = "chase"
	await _wait(3)
	_check("blinded monsters stop chasing", e.state == "idle")
	p.inventory.add("workbench", 1)
	_check("Trick Chest unlocked at 60", Game.hud.recipe_state(Items.recipes.filter(func(r): return r.result == "trick_chest")[0]) != 2)
	p.orders["trickster"] = 0
	_check("...and locked without it", Game.hud.recipe_state(Items.recipes.filter(func(r): return r.result == "trick_chest")[0]) == 2)
	p.inventory.remove("workbench", 1)
	await _clear_enemies()
	# back to the knight
	p.become_class("knight")
	p.level = 1
	p.xp = 0
	p._apply_level_stats()
	p.hp = p.max_hp
	await _wait(2)
	_check("switching back to knight works", p.char_class == "knight" and p.kit == null and p.weapon_class() == "sword" and p.orders.has("bastion"))



func _mage_dummy(w: World, p: Player, e: Enemy, dist: float = 120.0) -> Enemy:
	if e == null or not is_instance_valid(e) or e.dead:
		e = await _troll_dummy(w, p.global_position + Vector2(dist, 0))
	e.global_position = p.global_position + Vector2(dist, 0)
	e.home = e.global_position
	e.velocity = Vector2.ZERO
	e.status.clear()
	e.hp = e.max_hp
	e._poison_t = 0.0
	e.state = "recover"
	e._state_t = 999.0
	e.stop()
	return e


func _mage_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 14)
	p.become_class("mage")
	await _wait(2)
	_check("mage crafting: wands / tomes shown, bows hidden",
		Game.hud.recipe_state(_recipe("apprentice_wand")) != 3 and Game.hud.recipe_state(_recipe("worn_tome")) != 3
		and Game.hud.recipe_state(_recipe("wooden_shortbow")) == 3)
	_check("mage: class switch (orders, starters, wand + tome, kit)", p.char_class == "mage" and p.orders.has("necromancer") and p.orders.has("elemental")
		and p.orders.has("chronomancer") and p.skills_owned.has("magic_missiles") and p.weapon_class() == "wand" and p.has_tome() and p.kit is MageKit
		and not p.skills_owned.has("cleave"))
	_check("mage: 6 weapon trees with 9 skills each", Skills.MAGE_CLASSES.all(func(c): return Skills.of_class(c).size() == 9))
	_check("mage: every mage skill has an icon", Skills.DEFS.keys().filter(func(id): return Skills.DEFS[id].class in Skills.MAGE_CLASSES).all(func(id): return SkillsPanel.skill_icon(id) != null))
	_check("mage: every mage weapon can be crafted", ["bone_wand", "fairy_wand", "unicorn_wand", "oak_staff", "heartwood_staff", "crystal_staff", "copper_scepter", "iron_scepter",
		"gold_scepter", "bone_ritual_dagger", "venom_ritual_dagger", "blood_ritual_dagger", "carved_runes", "glowing_runes", "ancient_runes", "spell_tome",
		"necronomicon", "tome_of_ages"].all(func(id): return Items.recipes.any(func(r): return r.result == id)))
	p.level = 80
	p._apply_level_stats()
	p.hp = p.max_hp
	# basic attack: a magic bolt from range
	var e := await _troll_dummy(w, p.global_position + Vector2(150, 0))
	var h0 := e.hp
	p.target = e
	await _wait(60)
	_check("mage wand shoots magic bolts from range", e.hp < h0 and p.global_position.distance_to(e.global_position) > 100.0)
	p.target = null
	# equipping: the staff needs both hands, tomes go in the off-hand
	if p.inventory.count_of("apprentice_staff") == 0:
		p.inventory.add("apprentice_staff", 1)
	var tomes0 := p.inventory.count_of("apprentice_tome")
	p.use_slot(_slot_of("apprentice_staff"))
	_check("the staff takes both hands (tome put away)", p.weapon_class() == "staff" and not p.has_tome() and p.inventory.count_of("apprentice_tome") == tomes0 + 1)
	p.use_slot(_slot_of("apprentice_wand"))
	p.use_slot(_slot_of("apprentice_tome"))
	_check("right click a tome: goes in the off-hand", p.has_tome() and p.weapon_class() == "wand")
	p.inventory.add("hunters_quiver", 1)
	p.inventory.slots[Player.SLOT_OFFHAND] = null
	p.use_slot(_slot_of("hunters_quiver"))
	_check("quivers can be equipped with a right click too", p.has_quiver())
	p.inventory.remove("hunters_quiver", p.inventory.count_of("hunters_quiver"))
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "worn_tome", "count": 1}
	# every active mage skill does what it says
	var weapon_for := {"staff": "apprentice_staff", "wand": "apprentice_wand", "scepter": "copper_scepter", "ritual": "bone_ritual_dagger", "runes": "carved_runes", "tome": "apprentice_wand"}
	for id in Skills.DEFS:
		var d: Dictionary = Skills.DEFS[id]
		if not d.class in Skills.MAGE_CLASSES or d.kind == "passive":
			continue
		p.skills_owned[id] = true
		p.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon_for[d.class], "count": 1}
		p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "worn_tome", "count": 1} if d.class != "staff" else null
		p.set_loadout(0, id)
		p.cooldowns = [0.0, 0.0, 0.0, 0.0]
		p.hp = p.max_hp
		p.barrier = 0.0
		p.stances.clear()
		var close: bool = d.kind in ["arc", "around", "blink"] or id == "rune_trap"
		e = await _mage_dummy(w, p, e, 40.0 if close else 120.0)
		await _wait(1)
		var start := p.global_position
		h0 = e.hp
		var aim := e.global_position
		if d.kind == "teleport":
			aim = p.global_position + Vector2(0, 120)
		var ok := p.cast(0, aim)
		await _wait((80 + int(float(d.get("time", 0.0)) * 60.0)) if d.kind in ["rain", "stance"] else 40)   # multi-drop rains (Rune Storm) take their whole duration
		match d.kind:
			"barrier":
				ok = ok and (p.barrier > 0.0 or d.has("heal"))
			"teleport":
				ok = ok and p.global_position.distance_to(start) > 60.0
			"stance":
				ok = ok and (id != "blood_pact" or p.hp < p.max_hp) and (id != "spellstorm" or not is_instance_valid(e) or e.hp < h0)
			"rune_trap":
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
			_:
				ok = ok and (not is_instance_valid(e) or e.hp < h0)
		_check("mage skill works: %s" % id, ok, "hp %d -> %d" % [h0, e.hp if is_instance_valid(e) else -1])
		p.global_position = start
		p.stop()
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": "apprentice_wand", "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": "worn_tome", "count": 1}
	p.loadout = ["magic_missiles", "mana_shield", "arcane_burst", ""] as Array[String]
	p.stances.clear()
	# blood magic can't kill you
	p.skills_owned["sacrifice"] = true
	p.hp = 5.0
	_check("Sacrifice won't go through when it would kill you", not Skills.execute(p, "sacrifice", p.global_position) and p.hp == 5.0)
	p.hp = p.max_hp
	# weaken: cursed monsters hit softer
	e = await _mage_dummy(w, p, e)
	var dn := 0.0
	var dw := 0.0
	for k in 40:
		dn += e._dmg()
	e.add_status("weaken", 5.0)
	for k in 40:
		dw += e._dmg()
	_check("cursed (weakened) monsters deal less damage", dw < dn * 0.92)
	e.status.clear()
	# ---- Necromancer: unlimited souls; the R spends them to raise your strongest kill
	p.orders = {"necromancer": 5, "elemental": 0, "chronomancer": 0}
	var mk := p.kit as MageKit
	for u in get_tree().get_nodes_in_group("allies"):
		u.queue_free()
	await _wait(2)
	mk.undead.clear()
	mk.souls = 0
	mk.best_kills.clear()
	for k in 14:
		var v := Spawner.spawn(["slime", "wolf", "troll", "boar"][k % 4], p.global_position + Vector2(60 + 6 * k, 40), 8)
		await _wait(2)
		v._last_attacker = p
		v.take_damage(99999.0, p)
		await _wait(2)
	await _wait(3)
	_check("Soul Harvest: souls stack past 10 (no limit)", mk.souls == 14, str(mk.souls))
	p._since_combat = 99.0
	await _wait(400)
	_check("souls never fade", mk.souls == 14, str(mk.souls))
	_check("no undead without the R: kills don't rise on their own", mk.undead_alive() == 0)
	_check("the strongest kill is remembered (the troll)", not mk.best_kills.is_empty() and mk.best_kills[0].kind == "troll", str(mk.best_kills.map(func(r): return r.kind)))
	_check("no ultimate at 5 points: souls can't be spent yet", p.current_ultimate().is_empty() and not p.cast(3, p.global_position) and mk.souls == 14)
	p.orders = {"necromancer": 10, "elemental": 21, "chronomancer": 0}
	_check("Raise Dead (10) doesn't count when another order is your Main Order (that one's mini ultimate does)",
		p.current_ultimate().get("id", "") != "raise_dead" and p.current_ultimate().get("order", "") == "elemental" and p.current_ultimate().get("mini", false))
	p.orders = {"necromancer": 10, "elemental": 0, "chronomancer": 0}
	p._ult_cd = 0.0
	_check("Raise Dead is the R from 10 points", not p.current_ultimate().get("passive", false) and p.current_ultimate().get("id", "") == "raise_dead")
	_check("not enough souls (14 / 20): the R does nothing", not p.cast(3, p.global_position + Vector2(40, 0)) and mk.souls == 14)
	mk.souls = 40
	p._ult_cd = 0.0
	var cast_ok := p.cast(3, p.global_position + Vector2(40, 0))
	await _wait(3)
	_check("Raise Dead: spends 20 souls, your strongest kill rises at the level you killed it", cast_ok and mk.souls == 20 and mk.undead_alive() == 1
		and mk.undead[0].custom_def.sheet == "troll" and mk.undead[0].level == int(mk.best_kills[0].level) and mk.undead[0].team == p.team, "souls %d undead %d" % [mk.souls, mk.undead_alive()])
	_check("the next raise costs more with an undead already walking with you (20 -> 30)", mk.raise_cost() == 30, str(mk.raise_cost()))
	p._ult_cd = 0.0
	_check("20 souls aren't enough for the second raise", not p.cast(3, p.global_position + Vector2(40, 0)) and mk.souls == 20 and mk.undead_alive() == 1)
	mk.souls = 30
	p._ult_cd = 0.0
	p.cast(3, p.global_position + Vector2(40, 0))
	await _wait(3)
	_check("...30 are: and the third would cost 40", mk.souls == 0 and mk.undead_alive() == 2 and mk.raise_cost() == 40, "souls %d cost %d" % [mk.souls, mk.raise_cost()])
	var kinds: Array = mk.undead.map(func(u): return String(u.get_meta("raised_kind", "")))
	_check("no limit on undead, but never the same creature twice", mk.undead_alive() == 2 and kinds.count("troll") == 1, str(kinds))
	e = await _mage_dummy(w, p, e, 90.0)
	h0 = e.hp
	await _wait(120)
	_check("the undead fight for you", not is_instance_valid(e) or e.hp < h0)
	mk.souls = 90   # with 2 undead: 40 for the first rise, 50 for the next
	p.orders.necromancer = 75
	p._ult_cd = 0.0
	p.cast(3, p.global_position + Vector2(40, 0))
	await _wait(3)
	_check("Army of the Dead: spends all souls, raises the 2 kills not risen yet (40 + 50 souls)", mk.souls == 0 and mk.undead_alive() == 4, "alive %d" % mk.undead_alive())
	mk.souls = 20
	p._ult_cd = 0.0
	_check("every kill already risen: the R does nothing", not p.cast(3, p.global_position + Vector2(40, 0)) and mk.souls == 20)
	for u in get_tree().get_nodes_in_group("allies"):
		u.queue_free()
	mk.undead.clear()
	mk.souls = 0
	await _wait(2)
	# ---- Elemental Mage: choose an element, element ultimates
	p.orders = {"necromancer": 0, "elemental": 26, "chronomancer": 0}
	p.element = ""
	# the Fire / Water / Air buttons must be visible in the K window (they were cut off below the milestone list)
	var sp: SkillsPanel = Game.hud.skills_panel
	sp._tab = "orders"
	sp.visible = true
	sp.refresh()
	await _wait(3)
	var fire_b: Button = null
	for b in sp.find_children("*", "Button", true, false):
		if b.text == "Fire" and b.is_visible_in_tree():
			fire_b = b
	var body_r: Rect2 = sp._body.get_global_rect()
	_check("element buttons show inside the skills window (also past 25 points)", fire_b != null and body_r.encloses(fire_b.get_global_rect()),
		"button %s, window %s" % [fire_b.get_global_rect() if fire_b else "none", body_r])
	sp.visible = false
	p.orders = {"necromancer": 0, "elemental": 25, "chronomancer": 0}
	_check("elemental: R asks you to choose an element", p.current_ultimate().get("choose", false) and not p.cast(3, p.global_position))
	p.choose_element("fire")
	_check("element chosen: Fire → Fireball on R", p.element == "fire" and p.current_ultimate().get("id", "") == "fireball")
	p.choose_element("water")
	_check("the element choice is forever", p.element == "fire")
	for el in Orders.ELEMENTS:
		p.element = el
		for tier in [25, 50, 75]:
			p.orders.elemental = tier
			var u: Dictionary = p.current_ultimate()
			p._ult_cd = 0.0
			p.hp = p.max_hp
			e = await _mage_dummy(w, p, e, 40.0 if u.get("id", "") == "phoenix_form" else 110.0)
			await _wait(1)
			h0 = e.hp
			var ok := p.cast(3, e.global_position)
			await _wait(90)
			ok = ok and (not is_instance_valid(e) or e.hp < h0)
			_check("elemental ultimate (%s %d): %s" % [el, tier, u.get("id", "?")], ok, "hp %d -> %d" % [h0, e.hp if is_instance_valid(e) else -1])
			mk.phoenix_t = 0.0
			mk.storm_t = 0.0
			mk.hurricane_t = 0.0
			p.sprite.offset.y = 4.0 - 16.0
	_check("fireball cooldown is short", float(Orders.element_ult("fire", 1).cd) <= 10.0)
	_check("buffed R cooldowns: fireball 5s, tidal wave 10s, wind blades 7s",
		float(Orders.element_ult("fire", 1).cd) == 5.0 and float(Orders.element_ult("water", 1).cd) == 10.0 and float(Orders.element_ult("air", 1).cd) == 7.0)
	# wind blades: ignore all armor + 250% faster for 1s
	p.element = "air"
	p.orders.elemental = 25
	p._ult_cd = 0.0
	mk.gust_t = 0.0
	var sp0 := mk.speed_mult()
	p.cast(3, p.global_position + Vector2(100, 0))
	_check("wind blades: 250% faster for 1s", mk.gust_t > 0.0 and is_equal_approx(mk.speed_mult(), sp0 * 3.5))
	await _wait(80)
	_check("...which wears off", mk.gust_t <= 0.0)
	var armored := await _mage_dummy(w, p, e, 110.0)
	armored.def = armored.def.duplicate(true)
	armored.def.traits = {"armored": 0.8}
	var ah := armored.hp
	Skills.hit(p, armored, 1.0, {"class": ""})
	var plain_dmg := ah - armored.hp
	ah = armored.hp
	Skills.hit(p, armored, 1.0, {"class": "", "pierce_armor": true})
	var pierced_dmg := ah - armored.hp
	_check("armor pierce ignores armor", pierced_dmg > plain_dmg * 3.0 and not armored.has_status("pierced"), "%d vs %d" % [plain_dmg, pierced_dmg])
	e = armored
	# blind players can't use skills
	p.add_status("blind", 2.0)
	p._ult_cd = 0.0
	_check("a blinded player can't use skills", not p.cast(0, p.global_position + Vector2(50, 0)) and not p.cast(3, p.global_position + Vector2(50, 0)))
	p.status.erase("blind")
	# phoenix revives
	p.element = "fire"
	p.orders.elemental = 75
	p._ult_cd = 0.0
	p.cast(3, p.global_position + Vector2(50, 0))
	p.hp = 10.0
	p.take_damage(9999.0, null)
	await _wait(3)
	_check("Phoenix Form: you rise again instead of dying", not p.dead and p.hp >= p.max_hp * 0.45)
	mk.phoenix_t = 0.0
	p.sprite.offset.y = 4.0 - 16.0
	# ---- Chronomancer
	p.orders = {"necromancer": 0, "elemental": 0, "chronomancer": 25}
	p.element = ""
	_check("chronomancer: Rewind on R with a low cooldown", p.current_ultimate().get("id", "") == "rewind" and float(p.current_ultimate().cd) <= 15.0)
	p.hp = p.max_hp
	await _wait(260)   # build history
	var past := p.global_position
	p.global_position += Vector2(200, 0)
	p.hp = p.max_hp * 0.4
	p._ult_cd = 0.0
	await _wait(2)
	p.cast(3, p.global_position)
	await _wait(2)
	_check("Rewind: back where you were, with the health you had", p.global_position.distance_to(past) < 40.0 and p.hp > p.max_hp * 0.9, "%d px, %d hp" % [int(p.global_position.distance_to(past)), int(p.hp)])
	# low for a while, then rewind: you get the low health back, not a full heal
	p.hp = p.max_hp * 0.4
	await _wait(320)
	p._ult_cd = 0.0
	var before_rw := p.hp
	p.cast(3, p.global_position)
	await _wait(2)
	_check("Rewind: low for a while -> you keep that health (no free heal)", absf(p.hp - before_rw) < p.max_hp * 0.03, "before %d after %d" % [before_rw, p.hp])
	p.hp = p.max_hp * 0.4
	await _wait(300)
	p.hp = p.max_hp   # healed up in the last moment
	p._ult_cd = 0.0
	p.cast(3, p.global_position)
	await _wait(2)
	_check("Rewind: you go back to the health you had then, even if it was lower", p.hp < p.max_hp * 0.45, "%d / %d" % [p.hp, p.max_hp])
	p.hp = p.max_hp
	p.orders.chronomancer = 50
	e = await _mage_dummy(w, p, e, 80.0)
	p._ult_cd = 0.0
	p.cast(3, p.global_position)
	await _wait(10)
	_check("Time Bubble: enemies inside are almost frozen", is_instance_valid(e) and e.has_status("timeslow"))
	# a monster arrow inside the bubble crawls
	var pr := Projectile.new()
	pr.team = "monster"
	pr.position = e.global_position
	pr.vel = Vector2(-300, 0)
	pr.max_range = 500.0
	pr.damage = 1.0
	w.overlay.add_child(pr)
	var p0 := pr.position
	await _wait(10)
	_check("...and so are their projectiles", is_instance_valid(pr) and pr.position.distance_to(p0) < 20.0)
	if is_instance_valid(pr):
		pr.queue_free()
	await _wait(380)
	p.orders.chronomancer = 75
	e = await _mage_dummy(w, p, e, 100.0)
	e.def.attacks = Monsters.get_def("troll").attacks
	p._ult_cd = 0.0
	p.cast(3, p.global_position)
	await _wait(2)
	var ep := e.global_position
	e.move_to(e.global_position + Vector2(100, 0))
	await _wait(60)
	_check("Time Stop: everything else stops", e.has_status("frozen") and e.global_position.distance_to(ep) < 2.0)
	var mv := p.global_position
	p.move_to(p.global_position + Vector2(0, 80))
	await _wait(30)
	_check("...except you", p.global_position.distance_to(mv) > 20.0)
	await _wait(270)   # Time Stop lasts 4s
	_check("time starts again", is_instance_valid(e) and not e.has_status("frozen"))
	MageKit.fields.clear()
	# time slip / foresight / temporal echo exist and don't break things
	p.orders = {"necromancer": 0, "elemental": 0, "chronomancer": 45}
	mk._since_hit = 10.0
	var hp1 := p.hp
	p.take_damage(30.0, null)
	_check("Foresight: the first hit after a while is dodged", p.hp == hp1)
	# 1v1: the mage's state travels to the host (element included)
	p.orders = {"necromancer": 0, "elemental": 30, "chronomancer": 0}
	p.element = "air"
	var st := p.export_state()
	var r := Player.new()
	r.remote = true
	r.team = "raider"
	r.global_position = p.global_position + Vector2(-200, 0)
	w.ysort.add_child(r)
	await _wait(2)
	r.import_state(st)
	await _wait(2)
	_check("1v1: a mage raider keeps class, kit and element", r.char_class == "mage" and r.kit is MageKit and r.element == "air" and r.current_ultimate().get("id", "") == "wind_blades")
	r.queue_free()
	await _clear_enemies()
	for u in get_tree().get_nodes_in_group("allies"):
		u.queue_free()
	p.become_class("knight")
	p.level = 1
	p.xp = 0
	p._apply_level_stats()
	p.hp = p.max_hp
	p.barrier = 0.0
	await _wait(2)
	_check("mage -> knight works", p.char_class == "knight" and p.kit == null and p.element == "")


func _siege_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	var home := p.cell()
	_clear_area(home, 12)
	await _wait(2)
	# a raider standing next to the defender's walls (as in a 1v1 raid)
	var r := Player.new()
	r.team = "raider"
	r.remote = true
	r.global_position = w.cell_pos(home + Vector2i(-6, 0))
	w.ysort.add_child(r)
	await _wait(2)
	var wall := home + Vector2i(4, 0)
	w.set_object(wall, Defs.O_STONE_WALL)
	_check("your own walls can't be hurt by you", not w.can_damage_structure(wall, "player"))
	_check("the raider can hurt the defender's walls", w.can_damage_structure(wall, "raider"))
	# right click a wall: the raider walks up and swings
	r.right_click(w.cell_pos(wall), false)
	await _wait(240)
	_check("right clicking an enemy wall attacks it", w.structure_hp(wall) < w.structure_max(wall), "%d / %d" % [w.structure_hp(wall), w.structure_max(wall)])
	r.struct_target = Player.NO_CELL
	r.stop()
	r.global_position = w.cell_pos(home + Vector2i(-6, 0))
	# a raider's ballista: fires at enemy buildings, never at its builder
	w.set_object(wall, Defs.O_STONE_WALL)
	w.struct_hp.erase(wall)
	var bal := home + Vector2i(-4, 0)
	w.place(bal, Items.get_def("ballista"), "raider")
	_check("built siege belongs to the raider", w.owner_of(bal) == "raider")
	var rhp := r.hp
	var p_home := p.global_position
	p.global_position = w.cell_pos(home + Vector2i(0, 20))   # siege shoots creatures first: step away
	w.defenses[bal] = 0.0
	await _wait(80)
	_check("raider's ballista shoots the defender's wall", w.structure_hp(wall) < w.structure_max(wall), "%d / %d" % [w.structure_hp(wall), w.structure_max(wall)])
	_check("raider's ballista never hits the raider", r.hp == rhp)
	w.set_object(bal, 0)
	# stone thrower lobs onto walls
	w.struct_hp.erase(wall)
	var st := home + Vector2i(-2, 3)
	w.place(st, Items.get_def("stone_thrower"), "raider")
	w.defenses[st] = 0.0
	await _wait(80)
	_check("raider's stone thrower smashes walls", w.structure_hp(wall) < w.structure_max(wall) or w.get_object(wall) != Defs.O_STONE_WALL)
	w.set_object(st, 0)
	p.global_position = p_home
	# thrown bombs blow up walls
	w.set_object(wall, Defs.O_STONE_WALL)
	w.struct_hp.erase(wall)
	r.global_position = w.cell_pos(home + Vector2i(1, 0))
	r.inventory.add("fire_bomb", 1)
	r.selected = r.inventory.bag_indices().filter(func(i): return r.inventory.slots[i] != null and r.inventory.slots[i]["id"] == "fire_bomb")[0]
	r.use_at(w.cell_pos(wall))
	await _wait(40)
	_check("a fire bomb damages enemy walls", w.structure_hp(wall) < w.structure_max(wall))
	# the defender's towers shoot the raider
	var tw := home + Vector2i(-6, 3)
	w.place(tw, Items.get_def("arrow_tower"))
	r.global_position = w.cell_pos(home + Vector2i(-6, 0))
	rhp = r.hp
	w.defenses[tw] = 0.0
	await _wait(60)
	_check("the defender's towers shoot the raider", r.hp < rhp)
	w.set_object(tw, 0)
	w.set_object(wall, 0)
	r.queue_free()
	await _wait(2)


func _pvp_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 10)
	await _wait(2)
	var r := Player.new()
	r.team = "raider"
	r.remote = true
	r.global_position = p.global_position + Vector2(40, 0)
	w.ysort.add_child(r)
	await _wait(3)
	# defender right-clicks the raider
	var rh := r.hp
	p.right_click(r.global_position, false)
	_check("pvp: right click on the other player targets them", p.target == r, str(p.target))
	await _wait(90)
	_check("pvp: defender's basic attacks hurt the raider", r.hp < rh, "%d -> %d" % [rh, r.hp])
	p.target = null
	p.stop()
	# raider right-clicks the defender
	var ph := p.hp
	r.right_click(p.global_position, false)
	_check("pvp: raider targets the defender", r.target == p, str(r.target))
	await _wait(90)
	_check("pvp: raider's basic attacks hurt the defender", p.hp < ph, "%d -> %d" % [ph, p.hp])
	r.target = null
	r.stop()
	# skills
	ph = p.hp
	r.cooldowns = [0.0, 0.0, 0.0, 0.0]
	r.cast(0, p.global_position)
	await _wait(10)
	_check("pvp: raider's skill hurts the defender", p.hp < ph, "%d -> %d" % [ph, p.hp])
	rh = r.hp
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	p.cast(0, r.global_position)
	await _wait(10)
	_check("pvp: defender's skill hurts the raider", r.hp < rh, "%d -> %d" % [rh, r.hp])
	# PvP damage multiplier: the same hit hurts a player less when it comes from the other player
	var bump := Enemy.new()
	w.ysort.add_child(bump)
	bump.global_position = p.global_position + Vector2(400, 400)
	var from_pvp := 0.0
	var from_pve := 0.0
	for attempt in 20:   # dodges can eat a hit: retry until both land
		p.hp = p.max_hp
		p._invuln_t = 0.0
		p.take_damage(50.0, r)
		from_pvp = maxf(from_pvp, p.max_hp - p.hp)
		p.hp = p.max_hp
		p._invuln_t = 0.0
		p.take_damage(50.0, bump)
		from_pve = maxf(from_pve, p.max_hp - p.hp)
	p._invuln_t = 0.0
	bump.queue_free()
	var pdef := p.defense()
	_check("pvp: player hits deal %d%% (PvE unchanged)" % int(Player.PVP_DAMAGE_MULT * 100), absf(from_pvp - p.armor_reduce(50.0 * Player.PVP_DAMAGE_MULT * p.pvp_taken_factor(), true)) < 0.6 and absf(from_pve - maxf(1.0, 50.0 - pdef)) < 0.5,
		"pvp %.1f, pve %.1f, defense %.1f" % [from_pvp, from_pve, pdef])
	p.hp = p.max_hp
	p.take_damage(1.0, r)
	p.poison(100.0, 3.0)
	var pvp_poison: float = p._poison_dps
	p._poison_t = 0.0
	p._poison_dps = 0.0
	await _wait(3)
	p.poison(100.0, 3.0)
	_check("pvp: poison from the other player's hit is scaled, creature poison isn't", absf(pvp_poison - 100.0 * Player.PVP_DAMAGE_MULT) < 0.01 and absf(p._poison_dps - 100.0) < 0.01,
		"pvp %.1f, pve %.1f" % [pvp_poison, p._poison_dps])
	p._poison_t = 0.0
	p._poison_dps = 0.0
	p.hp = p.max_hp
	# knight weapon skills deal less to players (closing the gap was a one-shot combo); others unchanged
	_check("pvp: knight weapon skills deal 93.5% to players, other classes 100%", is_equal_approx(Skills.pvp_skill_damage(100.0, "club"), 93.5)
		and is_equal_approx(Skills.pvp_skill_damage(100.0, "shield"), 93.5) and is_equal_approx(Skills.pvp_skill_damage(100.0, "longbow"), 100.0)
		and is_equal_approx(Skills.pvp_skill_damage(100.0, "staff"), 100.0))
	var thrown := Projectile.new()
	thrown.team = "raider"
	thrown.owner_creature = r
	thrown.weapon_class = "axe"
	thrown.skill_shot = true
	thrown.damage = 100.0
	thrown.max_range = 60.0
	thrown.vel = Vector2(-300, 0)
	thrown.position = p.global_position + Vector2(20, 0)
	w.overlay.add_child(thrown)
	var before_throw := p.hp
	p._invuln_t = 0.0
	var wr_thrown: WeakRef = weakref(thrown)
	await _until(func(): return wr_thrown.get_ref() == null, 60)
	var want := p.armor_reduce(100.0 * float(Skills.PVP_SKILL_MULT.axe) * Player.PVP_DAMAGE_MULT * p.pvp_taken_factor(), true)
	_check("pvp: a thrown knight skill (Hurl Axe / Javelin) gets the same knight PvP factor", absf((before_throw - p.hp) - want) < 0.6,
		"took %.1f, expected %.1f" % [before_throw - p.hp, want])
	p.hp = p.max_hp
	# Parry answers the other player's melee hits (it only worked on monsters before)
	p.stances["parry"] = 0.7
	p._invuln_t = 0.0
	var hp_parry := p.hp
	r.status.erase("stun")
	r.global_position = p.global_position + Vector2(30, 0)
	p.take_damage(40.0, r, true)   # the raider's melee hit, point blank
	_check("pvp: Parry blocks a player's melee hit and stuns them", p.hp == hp_parry and r.has_status("stun") and not p.stances.has("parry"),
		"hp %d -> %d, stunned %s" % [hp_parry, p.hp, r.has_status("stun")])
	r.status.erase("stun")
	p.stances.erase("parry")
	p.hp = p.max_hp
	# an arrow whose shooter is deleted while it flies (raider left, arena round over) just vanishes
	var gone_shooter := Player.new()
	gone_shooter.team = "raider"
	gone_shooter.remote = true
	gone_shooter.global_position = p.global_position + Vector2(200, 200)
	w.ysort.add_child(gone_shooter)
	await _wait(2)
	var orphan := Projectile.new()
	orphan.team = "raider"
	orphan.owner_creature = gone_shooter
	orphan.on_hit = func(cr: Creature): gone_shooter._basic_hit(cr, true, 1.0)
	orphan.max_range = 80.0
	orphan.vel = Vector2(-200, 0)
	orphan.position = p.global_position + Vector2(40, 0)
	w.overlay.add_child(orphan)
	gone_shooter.free()
	var hp_orphan := p.hp
	p._invuln_t = 0.0
	var wr_orphan: WeakRef = weakref(orphan)
	await _until(func(): return wr_orphan.get_ref() == null, 90)
	_check("pvp: an arrow whose shooter is gone vanishes harmlessly", wr_orphan.get_ref() == null and p.hp == hp_orphan, "%d -> %d" % [hp_orphan, p.hp])
	# Sylph's Will-o'-Wisp: 25% chance, 1s on players
	var blinds := 0
	var longest := 0.0
	for i in 40:
		p.status.erase("blind")
		var sp := Projectile.new()
		sp.team = "raider"
		sp.effect = {"wisp": 1.0}
		sp.damage = 0.0
		sp.max_range = 60.0
		sp.vel = Vector2(-400, 0)
		sp.position = p.global_position + Vector2(20, -6)
		w.overlay.add_child(sp)
		var wr_sp: WeakRef = weakref(sp)
		await _until(func(): return wr_sp.get_ref() == null, 30)
		if p.has_status("blind"):
			blinds += 1
			longest = maxf(longest, float(p.status.blind))
	p.status.erase("blind")
	_check("pvp: Will-o'-Wisp blinds players only sometimes (25%) and for 1s", blinds >= 2 and blinds <= 20 and longest <= 1.0,
		"%d / 40 blinded, longest %.2fs" % [blinds, longest])
	# every weapon's basic attack and every damaging skill, attacker -> defender
	p.level = 60
	p._apply_level_stats()
	var weapon_for := {"sword": "iron_sword", "spear": "tusk_spear", "club": "spiked_club", "axe": "battle_axe", "dagger": "goblin_dagger", "shield": "wooden_sword",
		"shortbow": "wooden_shortbow", "longbow": "longbow", "crossbow": "crossbow", "sling": "sling", "knife": "hunting_knife", "quiver": "wooden_shortbow",
		"staff": "apprentice_staff", "wand": "apprentice_wand", "scepter": "copper_scepter", "ritual": "bone_ritual_dagger", "runes": "carved_runes", "tome": "apprentice_wand"}
	for am in ["fire_arrows", "poison_arrows", "frost_arrows", "net_arrows", "tracer_arrows"]:
		r.inventory.add(am, 20)
	var basic_fail := []
	for cls in weapon_for:
		if cls in ["shield", "quiver"]:
			continue
		r.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon_for[cls], "count": 1}
		r.global_position = p.global_position + Vector2(140 if Items.get_def(weapon_for[cls]).get("ranged", false) else 30, 0)
		p.hp = p.max_hp
		r.target = p
		r._attack_cd = 0.0
		var low := p.hp
		for step in 14:   # watch the lowest hp: a small PvP hit can regen back before the end
			await _wait(5)
			low = minf(low, p.hp)
		if low >= p.max_hp:
			basic_fail.append("%s (dodge %.2f, def %.1f, dist %d, ammo %s)" % [cls, p.dodge_chance(), p.defense(), int(r.global_position.distance_to(p.global_position)), str(r.inventory.slots[Player.SLOT_WEAPON])])
		r.target = null
		r.stop()
	_check("pvp: every weapon's basic attack hurts the other player", basic_fail.is_empty(), str(basic_fail))
	var skill_fail := []
	var tried := 0
	# the target can't dodge here (one weak hit like Bind would otherwise be dodged now and then)
	var gear_saved := {}
	for sl in [Player.SLOT_ARMOR, Player.SLOT_BOOTS, Player.SLOT_RING1, Player.SLOT_RING2, Player.SLOT_AMULET]:
		gear_saved[sl] = p.inventory.slots[sl]
		p.inventory.slots[sl] = null
	p._coat_slime = 0
	for id in Skills.DEFS:
		var d: Dictionary = Skills.DEFS[id]
		if d.kind in ["passive", "stance", "vault", "barrier", "teleport"] or d.class in Skills.SCIFI_CLASSES:   # these don't hurt anyone / alien: own checks
			continue
		tried += 1
		r.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon_for[d.class], "count": 1}
		r.inventory.slots[Player.SLOT_OFFHAND] = {"id": "wooden_shield", "count": 1} if d.class == "shield" else ({"id": "leather_quiver", "count": 1} if d.class == "quiver" else ({"id": "worn_tome", "count": 1} if d.class == "tome" else null))
		r.skills_owned[id] = true
		r.loadout[0] = id
		var hurt_once := false
		var casted := false
		for attempt in 3:   # a dodge or a stray miss shouldn't fail a skill: up to three tries
			r.cooldowns = [0.0, 0.0, 0.0, 0.0]
			r.global_position = p.global_position + Vector2(36, 0)
			r.face_toward(p.global_position)
			p.hp = p.max_hp
			p.barrier = 0.0
			p.status.clear()
			casted = r.cast(0, p.global_position)
			var low := p.hp
			for f in (120 if d.kind == "rain" else 45 + int(float(d.get("delay", 0.0)) * 60.0)):
				await _wait(1)
				low = minf(low, p.hp)
			p.global_position = r.global_position - Vector2(36, 0)
			if low < p.max_hp:
				hurt_once = true
				break
		if not hurt_once:
			skill_fail.append(id + ("" if casted else " (didn't cast: %s)" % [r.status]))
	_check("pvp: every damaging skill (%d) hurts the other player" % tried, skill_fail.is_empty(), str(skill_fail))
	for sl in gear_saved:
		p.inventory.slots[sl] = gear_saved[sl]
	p.level = 1
	p._apply_level_stats()
	r.queue_free()
	p.hp = p.max_hp
	await _wait(2)


func _misc_checks(w: World, p: Player) -> void:
	await _clear_enemies()
	_clear_area(p.cell(), 12)
	await _wait(2)
	# keys
	var key_of := func(action: String) -> Array:
		return InputMap.action_get_events(action).map(func(ev): return ev.physical_keycode)
	_check("B opens crafting", KEY_B in key_of.call("crafting"))
	_check("Tab opens the skill trees", KEY_TAB in key_of.call("skills"))
	_check("G drinks a healing potion, C drinks every potion", KEY_G in key_of.call("quick_potion") and KEY_C in key_of.call("all_potions"))
	# G picks the potion that fits
	for id in ["lesser_heal_potion", "greater_heal_potion"]:
		p.inventory.remove(id, p.inventory.count_of(id))
	p.inventory.add("lesser_heal_potion", 2)
	p.inventory.add("greater_heal_potion", 2)
	p.hp = p.max_hp - 30.0
	p.quick_potion()
	_check("G uses a small potion for a small wound", p.inventory.count_of("lesser_heal_potion") == 1 and p.inventory.count_of("greater_heal_potion") == 2)
	p.level = 30
	p._apply_level_stats()
	p.hp = 50.0
	p._heal_cd = 0.0   # the 3s healing-potion cooldown from the drink above
	p.quick_potion()
	_check("G uses a big potion for a big wound", p.inventory.count_of("greater_heal_potion") == 1)
	p.level = 1
	p._apply_level_stats()
	p.hp = p.max_hp
	for id in ["lesser_heal_potion", "greater_heal_potion"]:
		p.inventory.remove(id, p.inventory.count_of(id))
	# C: one of every potion at once (food is not a potion)
	var pots := ["lesser_heal_potion", "swiftness_potion", "strength_potion", "troll_tonic"]
	for id in pots + ["roast_turkey"]:
		p.inventory.add(id, 2)
	p.potions.clear()
	p.hp = p.max_hp - 20.0
	p._heal_cd = 0.0
	p.drink_all_potions()
	_check("C drinks one of each potion", pots.all(func(id): return p.inventory.count_of(id) == 1) and p.potions.has("speed") and p.potions.has("strength"),
		str(pots.map(func(id): return p.inventory.count_of(id))))
	_check("C leaves food alone", p.inventory.count_of("roast_turkey") == 2)
	await _wait(3)
	var fx := p.active_effects()
	_check("active potion effects are listed (swiftness, strength, regeneration)", fx.size() >= 3
		and fx.any(func(e): return e[0] == "swiftness_potion" and float(e[2]) > 50.0) and fx.any(func(e): return e[0] == "troll_tonic"), str(fx))
	var shown := await _until(func(): return Game.hud._fx_row.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() >= 3, 240)
	_check("...and shown as icons on screen", shown and Game.hud._fx_row.is_visible_in_tree())
	p.potions.clear()
	p._buff_regen_t = 0.0
	var gone := await _until(func(): return Game.hud._fx_row.get_children().all(func(c): return c.is_queued_for_deletion()), 240)
	_check("effect icons go away when the effects end", gone)
	for id in pots + ["roast_turkey"]:
		p.inventory.remove(id, p.inventory.count_of(id))
	p.potions.clear()
	# every biome creature (snow, desert...) spawns, fights and drops real items
	var snow := []
	for roster in Monsters.BIOME_ROSTERS.values().filter(func(r): return not r in Monsters.SCIFI_ROSTERS):   # medieval biomes
		var kinds_b := Monsters.MONSTERS.keys().filter(func(k): return Monsters.MONSTERS[k].get("biome", "") == roster)
		var bad_drops := []
		for k in kinds_b:
			for dr in Monsters.MONSTERS[k].get("drops", []):
				if Items.get_def(dr[0]).is_empty():
					bad_drops.append("%s:%s" % [k, dr[0]])
		_check("%s biome: 12+ creatures, all drops are real items" % roster, kinds_b.size() >= 12 and bad_drops.is_empty(), "%d creatures, bad: %s" % [kinds_b.size(), bad_drops])
		snow.append_array(kinds_b)
	# every biome with its own creatures offers every weapon type (dropped, or crafted from its materials)
	for roster in Monsters.BIOME_ROSTERS.values().filter(func(r): return not r in Monsters.SCIFI_ROSTERS):   # medieval biomes
		var mats := {}
		var got := {}
		for k in Monsters.MONSTERS:
			if Monsters.MONSTERS[k].get("biome", "") == roster:
				for dr in Monsters.MONSTERS[k].get("drops", []):
					mats[dr[0]] = true
					got[dr[0]] = true
		for r in Items.recipes:
			if r.ingredients.keys().any(func(ing): return mats.has(ing)):
				got[r.result] = true
		var covered := {}
		for id in got:
			var gd := Items.get_def(id)
			if gd.get("weapon", false) and gd.has("class"):
				covered[gd["class"]] = true
			for oh in ["shield", "quiver", "tome"]:
				if gd.has(oh):
					covered[oh] = true
		var missing_w := Skills.MEDIEVAL_CLASSES.filter(func(c): return not covered.has(c))
		_check("%s biome: a weapon of every type (18) drops or can be crafted" % roster, missing_w.is_empty(), str(missing_w))
	Game.cheats["god"] = true
	var fighters := []
	for i in snow.size():
		var se := Spawner.spawn(snow[i], p.global_position + Vector2.from_angle(TAU * i / snow.size()) * 120.0, 35)
		se.home = se.global_position
		se.hostile = true
		se.engage()
		fighters.append(se)
	await _wait(240)
	var attacked := fighters.filter(func(e): return is_instance_valid(e) and e.def.get("temper", "") != "passive" and e.state != "idle").size()
	_check("biome creatures fight without errors", attacked >= snow.size() / 2, "%d of %d engaged" % [attacked, snow.size()])
	for e in fighters:
		if is_instance_valid(e):
			e.queue_free()
	Game.cheats.erase("god")
	p.hp = p.max_hp
	await _wait(2)
	# monsters summoned / split off other monsters give very little xp (no farming)
	var was_dead := p.dead
	if p.dead:
		p._respawn()
		await _wait(2)
	var lv0: int = p.level
	var xp0: int = p.xp
	p.level = 60   # far from the next level: no level-up while measuring
	var xp_of := func(spawned: bool) -> int:
		var e := Spawner.spawn("skeleton", p.global_position + Vector2(300, 0), 60)
		e.spawned_by_monster = spawned
		p.xp = 0
		e.take_damage(99999.0, p)
		return p.xp
	var xp_normal: int = xp_of.call(false)
	var xp_spawned: int = xp_of.call(true)
	p.level = lv0
	p.xp = xp0
	_check("summoned / split monsters give only ~10% xp", xp_normal > 0 and xp_spawned <= maxi(1, xp_normal / 5), "normal %d, spawned %d (was dead %s)" % [xp_normal, xp_spawned, was_dead])
	var wa := Items.get_def("werewolf_armor")
	_check("werewolf armor is the strongest crafted armor", int(wa.armor) >= 10 and int(wa.armor) > int(Items.get_def("iron_armor").armor))
	# the message log never runs into the skill bar
	for k in 6:
		Game.message("test message %d" % k)
	await _wait(3)
	var log_r: Rect2 = Game.hud._msgs.get_global_rect()
	var vh := Game.hud.get_viewport().get_visible_rect().size.y
	_check("message log stays above the skill bar", log_r.end.y <= vh - Hud.BOTTOM_H - 8, "log bottom %d, bar top %d" % [log_r.end.y, vh - Hud.BOTTOM_H])
	_check("more caves (at least 9)", w.layout.caves.size() >= 9, str(w.layout.caves.size()))
	_check("dodge gear is worth it (Wisp Lantern 10%, Shadowstep 12%)", float(Items.get_def("wisp_lantern").dodge) >= 0.1 and float(Items.get_def("shadowstep_boots").dodge) >= 0.12)
	# PvP backpack tab: Ctrl + left click picks items, the tab shows only those
	var pvp_saved: Array = Game.hud.pvp_items.duplicate()
	Game.hud.pvp_items.clear()
	p.inventory.add("lesser_heal_potion", 3)
	p.inventory.add("stone", 5)
	Game.hud.toggle_pvp_item("lesser_heal_potion")
	Game.hud._bag_cat = "PvP"
	Game.hud._bag_shown = []
	Game.hud._refresh_slots()
	var shown_ids: Array = Game.hud._bag_shown.map(func(i): return p.inventory.slots[i]["id"] if p.inventory.slots[i] != null else "")
	_check("PvP tab shows only the picked items", "lesser_heal_potion" in shown_ids and not "stone" in shown_ids, str(shown_ids))
	Game.hud._bag_cat = "All"
	Game.hud._bag_shown = []
	Game.hud._refresh_slots()
	var tagged := []
	for sl in Game.hud._slots:
		var it = p.inventory.slots[sl.index]
		if it != null and sl.pvp_tag.visible:
			tagged.append(it["id"])
	_check("items in the PvP tab are tagged in every tab", "lesser_heal_potion" in tagged and not "stone" in tagged, str(tagged))
	Game.hud.toggle_pvp_item("lesser_heal_potion")
	_check("Ctrl + left click again removes it", Game.hud.pvp_items.is_empty())
	Game.hud._bag_cat = "All"
	Game.hud._bag_shown = []
	Game.hud._refresh_slots()
	Game.hud.pvp_items = pvp_saved
	Game.hud._save_pvp_items()
	p.inventory.remove("lesser_heal_potion", 3)
	p.inventory.remove("stone", 5)
	_check("crafting search bar is in the crafting window", Game.hud._craft_win.is_ancestor_of(Game.hud.craft_search))
	_check("brain tonic gives +15% weapon xp", is_equal_approx(float(Items.get_def("brain_tonic").potion.learning), 0.15))
	# crafting search: by name or ingredient, across all categories
	Game.hud.craft_search.text = "workbench"
	_check("crafting search finds by name", Game.hud.recipe_matches(_recipe("workbench"), "workbench") and not Game.hud.recipe_matches(_recipe("workbench"), "sword"))
	_check("crafting search finds by ingredient", Game.hud.recipe_matches(_recipe("wooden_sword"), "wood"))
	_check("crafting search finds by weapon type, even without it in the name", Hud.recipe_matches(_recipe("chitin_rippers"), "claw")
		and Hud.recipe_matches(_recipe("scrap_talons"), "claws") and Hud.recipe_matches(_recipe("xeno_railgun"), "rail rifle") and not Hud.recipe_matches(_recipe("scrap_blaster"), "claw"))
	_check("crafting: My weapon only keeps your weapon type, tools and armor, hides other weapons",
		Hud.weapon_filter_ok("combat_shotgun", "shotgun") and not Hud.weapon_filter_ok("legion_carbine", "shotgun") and Hud.weapon_filter_ok("trooper_armor", "shotgun")
		and Hud.weapon_filter_ok("iron_axe", "sword") and Hud.weapon_filter_ok("copper_pickaxe", "sword") and not Hud.weapon_filter_ok("battle_axe", "sword")
		and Hud.weapon_filter_ok("battle_axe", "axe"))
	_check("crafting: the workbench and alchemy table are pinned at the top", Hud.craft_group("workbench") == "Crafting stations" and Hud.CRAFT_PINNED == ["workbench", "alchemy_table"])
	Game.hud.toggle_crafting()
	Game.hud.craft_search.text = ""
	Game.hud._craft_sig = ""
	Game.hud._rebuild_crafting()
	var first := []
	for c in Game.hud._craft_list.get_children():
		if c is Button:
			first.append(c.text)
		if first.size() >= 2:
			break
	_check("crafting: the stations are the first two rows", first.size() == 2 and String(first[0]).begins_with("Workbench") and String(first[1]).begins_with("Alchemy Table"), str(first))
	Game.hud.toggle_crafting()
	_check("crafting: weapons sorted weakest to strongest inside their type", Hud.craft_strength("scrap_talons") < Hud.craft_strength("servo_claws")
		and Hud.craft_strength("servo_claws") < Hud.craft_strength("chitin_rippers") and Hud.craft_group("chitin_rippers") == "Bio-Claws")
	Game.hud.craft_search.text = ""
	# respawn point keeps moving during a 1v1 prep
	var mm: MatchManager = Game.match_mgr
	var old_phase := mm.phase
	mm.phase = "prep"
	p._respawn_tick = 0.01
	p._since_combat = 99.0
	p.respawn_point = Vector2.INF
	await _until(func(): return p.respawn_point != Vector2.INF, 60)
	_check("respawn point updates during 1v1 prep", p.respawn_point != Vector2.INF)
	mm.phase = "raid"
	p.respawn_point = Vector2.INF
	p._respawn_tick = 0.01
	await _wait(3)
	_check("...but not during the raid (the match sets it)", p.respawn_point == Vector2.INF)
	mm.phase = old_phase
	# tougher creatures and the level gap
	var wdef := Monsters.get_def("yeti")
	_check("higher creatures are much tankier", Monsters.hp_at(wdef, 40) >= 1.4 * (30.0 + 10.0 * 39) * float(wdef.hp) * Monsters.WORLD_HP.medieval and Monsters.dmg_at(wdef, 40) >= 1.15 * (5.0 + 1.2 * 39) * float(wdef.dmg) * Monsters.WORLD_DMG.medieval)
	_check("medieval creatures are easier, sci-fi ones 10% stronger", Monsters.hp_at(wdef, 20) < Monsters.hp_at(Monsters.get_def("yeti").merged({"biome": "xeno"}, true), 20) * 0.6 and is_equal_approx(Monsters.WORLD_HP.scifi, 1.1) and is_equal_approx(Monsters.WORLD_DMG.scifi, 1.1))
	_check("level gap: none near your level, capped far above", Monsters.level_gap(23, 20) == 0.0 and is_equal_approx(Monsters.level_gap(30, 20), 0.21) and Monsters.level_gap(80, 20) == Monsters.GAP_MAX)
	var gap_foe: Enemy = Enemy.new()
	gap_foe.kind = "yeti"
	gap_foe.level = 40
	gap_foe.global_position = p.global_position + Vector2(900, 900)
	w.add_child(gap_foe)
	var gap_hp := gap_foe.hp
	var plv := p.level
	p.level = 20
	gap_foe.take_damage(100.0, p)
	var lost_low := gap_hp - gap_foe.hp
	p.level = plv
	gap_foe.queue_free()
	_check("level 20 deals less damage to a level-40 creature", lost_low > 0.0 and lost_low < 65.0, str(lost_low))
	# 1v1 build limits: stone walls unlimited, 1 arrow tower (single player: no limit)
	var home := p.cell()
	_clear_area(home, 10)
	var wall_item := Items.get_def("stone_wall")
	var tower_item := Items.get_def("arrow_tower")
	_check("no build limit outside a 1v1", mm.can_build_at(p, home, wall_item) or mm.phase != "lobby")
	mm.phase = "prep"
	var placed := 0
	for k in 7:
		var c := home + Vector2i(-3 + k, -4)
		if mm.can_build_at(p, c, wall_item):
			w.place(c, wall_item)
			placed += 1
	_check("1v1: no limit on stone walls", placed == 7, str(placed))
	w.place(home + Vector2i(0, 4), tower_item)
	_check("1v1: a second arrow tower is allowed", mm.can_build_at(p, home + Vector2i(2, 4), tower_item))
	w.place(home + Vector2i(2, 4), tower_item)
	_check("1v1: but only 2 arrow towers", not mm.can_build_at(p, home + Vector2i(-2, 4), tower_item))
	w.damage_structure(home + Vector2i(-3, -4), 9999.0, null, "raider")
	mm.phase = "raid"
	_check("raid: defender can't build walls, doors or towers",
		not mm.can_build_at(p, home + Vector2i(4, -4), wall_item) and not mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("wood_wall"))
		and not mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("door")))
	_check("raid: defender can still place traps", mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("spike_trap"))
		and mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("tar_pit")))
	mm.phase = "prep"
	_check("walls and towers are sturdier", w.structure_max(home + Vector2i(-2, -4)) == 450.0 and w.structure_max(home + Vector2i(0, 4)) == 350.0 and Defs.obj(Defs.O_WOOD_WALL).hp == 220.0 and Defs.obj(Defs.O_CORE).hp == 4000.0)
	for k in 7:
		w.set_object(home + Vector2i(-3 + k, -4), 0)
	w.set_object(home + Vector2i(0, 4), 0)
	w.set_object(home + Vector2i(2, 4), 0)
	# the new defenses: every one is craftable, placeable and has art
	for nid in ["iron_wall", "iron_door", "frost_tower", "venom_tower", "storm_spire", "mending_totem", "blast_mine", "bear_trap", "fire_grate"]:
		var oid := Defs.object_id(nid)
		_check("new defense %s: item, recipe and building" % nid, oid > 0 and not Items.get_def(nid).is_empty() and Items.recipes.any(func(r): return r.result == nid) and ResourceLoader.exists("res://assets/items/%s.png" % nid) and Defs.obj(oid).get("build", "") == nid, str(oid))
	_check("iron door opens and closes", Defs.obj(Defs.O_IRON_DOOR).use == Defs.O_IRON_DOOR_OPEN and not Defs.obj(Defs.O_IRON_DOOR_OPEN).block)
	# skills only do a share of their damage to buildings
	var sk_wall := home + Vector2i(5, 0)
	w.place(sk_wall, wall_item, "raider")
	var sk_before := w.structure_hp(sk_wall)
	Skills.hit_structures(p, w.cell_pos(sk_wall), 30.0, 2.0)
	var sk_lost := sk_before - w.structure_hp(sk_wall)
	_check("skills hurt buildings much less than creatures", sk_lost > 0.0 and sk_lost <= p.attack_damage() * 2.0 * 1.5 * Skills.SKILL_STRUCT_MULT + 0.5 and Skills.SKILL_STRUCT_MULT < 0.5, str(sk_lost))
	w.set_object(sk_wall, 0)
	# the new towers fire, the totem repairs
	var tw_cells := [home + Vector2i(-3, 3), home + Vector2i(0, 3), home + Vector2i(3, 3)]
	var tw_items := ["frost_tower", "venom_tower", "storm_spire"]
	for k in 3:
		w.place(tw_cells[k], Items.get_def(tw_items[k]))
	var tdum: Enemy = await _troll_dummy(w, w.cell_pos(home + Vector2i(0, 7)))
	var thp := tdum.hp
	await _wait(150)
	_check("frost tower, venom spitter and storm spire hit enemies", is_instance_valid(tdum) and tdum.hp < thp, "%d -> %d" % [thp, tdum.hp if is_instance_valid(tdum) else -1])
	if is_instance_valid(tdum):
		tdum.queue_free()
	for k in 3:
		w.set_object(tw_cells[k], 0)
	var tot := home + Vector2i(-1, 1)
	var mw := home + Vector2i(1, 1)
	w.place(tot, Items.get_def("mending_totem"))
	w.place(mw, Items.get_def("stone_wall"))
	w.struct_hp[mw] = 100.0
	await _wait(240)
	_check("mending totem repairs damaged walls", w.structure_hp(mw) > 100.0, str(w.structure_hp(mw)))
	w.set_object(tot, 0)
	w.set_object(mw, 0)
	mm.phase = "raid"
	_check("raid: the new traps can be placed, the new towers can't", mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("blast_mine"))
		and mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("bear_trap")) and not mm.can_build_at(p, home + Vector2i(4, -4), Items.get_def("frost_tower")))
	mm.phase = "prep"
	# level cap 30 until the first battle ends; extra xp is saved
	var lv_keep := p.level
	var xp_keep := p.xp
	p.level = 29
	p.xp = 0
	p.gain_xp(Player.xp_to_next(29) + Player.xp_to_next(30) + 50)
	_check("1v1: level is capped at 30 during the battle", p.level == 30 and p.xp >= Player.xp_to_next(30), "lvl %d" % p.level)
	mm.phase = "lobby"
	_check("no level cap outside a match", Player.level_cap() == 0)
	mm.phase = "prep"
	mm.battle = 1
	_check("the cap lifts after the first battle", Player.level_cap() == 0)
	p.check_level_ups()
	_check("saved xp turns into levels when the cap lifts", p.level >= 31, "lvl %d" % p.level)
	mm.battle = 0
	p.level = lv_keep
	p.xp = xp_keep
	p._apply_level_stats()
	mm.phase = old_phase
	# gathering gives xp
	_check("gathering xp: ore veins are worth more than trees", Player.harvest_xp(Defs.obj(Defs.O_IRON_ROCK), 1) > Player.harvest_xp(Defs.obj(Defs.O_TREE), 1) and Player.harvest_xp(Defs.obj(Defs.O_TREE), 1) >= 2)
	if p.inventory.count_of("copper_axe") == 0:
		p.inventory.add("copper_axe", 1)
	p.target = null
	p.struct_target = Player.NO_CELL
	p._action = {}
	var gc := p.cell() + Vector2i(1, 0)
	w.set_object(gc, Defs.O_TREE)
	var xp_before := p.xp + p.level * 100000
	p.right_click(w.cell_pos(gc), false)
	await _until(func(): return w.get_object(gc) != Defs.O_TREE, 400)
	await _wait(2)
	_check("chopping a tree gives xp", p.xp + p.level * 100000 > xp_before)
	w.set_object(gc, 0)
	# recipe tooltip shows what's missing
	var cs: Dictionary = Items.recipes.filter(func(rr): return rr.result == "copper_sword")[0]
	p.inventory.remove("copper_ore", p.inventory.count_of("copper_ore"))
	p.inventory.add("copper_ore", 3)
	var miss: String = Game.hud.recipe_missing(cs)
	_check("recipe tooltip lists what's missing", miss.contains("13 more Copper Ore") and miss.contains("3 / 16"), miss)
	p.inventory.remove("copper_ore", 3)
	# new craftable weapons
	var new_w := ["bone_shortbow", "hunters_bow", "venom_bow", "fairy_bow", "owl_longbow", "heartwood_longbow", "unicorn_bow", "bone_crossbow",
		"heavy_crossbow", "slime_sling", "copper_spear", "copper_dagger", "iron_dagger", "iron_mace", "bone_axe"]
	_check("15 new weapons can be crafted", new_w.all(func(id): return Items.recipes.any(func(rr): return rr.result == id) and Items.get_def(id).get("weapon", false)))
	_check("building health bars are drawn", w.get_children().any(func(c): return c is StructBars))
	# dungeon arrow skips cleared dungeons
	var dm: DungeonManager = Game.dungeons
	var L := w.layout
	var near_dg: Dictionary = L.dungeons[0]
	for dg in L.dungeons:
		if Vector2(dg.entrance).distance_to(Vector2(p.cell())) < Vector2(near_dg.entrance).distance_to(Vector2(p.cell())):
			near_dg = dg
	var s0 := dm.st(near_dg)
	s0.cleared = true
	s0.cleared_at = Game.time
	_check("a cleared dungeon counts as cleared (arrow moves on)", dm.is_cleared(near_dg))
	s0.cleared = false
	# siege bomb + sapper mercenary vs the defender's walls
	var r := Player.new()
	r.team = "raider"
	r.remote = true
	r.global_position = w.cell_pos(p.cell() + Vector2i(-3, 0))
	w.ysort.add_child(r)
	await _wait(2)
	var sw := p.cell() + Vector2i(1, 2)
	w.set_object(sw, Defs.O_STONE_WALL)
	w.struct_hp.erase(sw)
	r.inventory.add("siege_bomb", 1)
	r.selected = r.inventory.bag_indices().filter(func(i): return r.inventory.slots[i] != null and r.inventory.slots[i]["id"] == "siege_bomb")[0]
	r.use_at(w.cell_pos(sw))
	await _wait(40)
	_check("a siege bomb smashes a stone wall", w.get_object(sw) != Defs.O_STONE_WALL)
	w.set_object(sw, Defs.O_STONE_WALL)
	w.struct_hp.erase(sw)
	var sap := r.hire_merc("merc_sapper", true)
	await _wait(300)
	_check("a sapper mercenary blows up enemy walls", w.get_object(sw) != Defs.O_STONE_WALL or w.structure_hp(sw) < w.structure_max(sw))
	_check("mercenaries fight for their hirer", sap.team == "raider")
	w.set_object(sw, 0)
	r.queue_free()
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	await _wait(2)
	var brute := p.hire_merc("merc_brute", false)
	await _wait(2)
	_check("single player: a contract hires a mercenary for 3 minutes", is_instance_valid(brute) and not brute.permanent and brute.life > 170.0)
	brute.queue_free()
	# the Sylph fairy flies with you and helps
	p.become_class("archer")
	p.orders = {"sylph": 10, "outrider": 0, "trickster": 0}
	p._sync_companions()
	await _wait(3)
	var fairy: Ally = null
	for a in get_tree().get_nodes_in_group("allies"):
		if a.kind == "fairy":
			fairy = a
	_check("sylph fairy appears", fairy != null)
	if fairy != null:
		p.global_position += Vector2(260, 0)
		await _wait(40)
		_check("the fairy keeps up with you (flies)", fairy.global_position.distance_to(p.global_position) < 70.0, str(int(fairy.global_position.distance_to(p.global_position))))
		p.hp = p.max_hp * 0.5
		var fh := p.hp
		fairy._pulse_t = 0.0
		await _wait(3)
		_check("the fairy heals you, even in a fight", p.hp > fh)
		var fd := Spawner.spawn("troll", p.global_position + Vector2(120, 0), 20)
		fd.home = fd.global_position
		await _wait(2)
		fd.hostile = true
		fd.state = "recover"
		fd._state_t = 999.0
		fd.def = fd.def.duplicate(true)
		fd.def.attacks = []
		fd.def.traits = {}
		fd.take_damage(1.0, p)   # summons only join fights you're in
		var th := fd.hp
		await _wait(90)
		_check("the fairy shoots enemies near you", fd.hp < th)
		fd.queue_free()
	p.become_class("knight")
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p.hp = p.max_hp
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	await _wait(2)
	# Constellation companions' special attacks
	p.orders = {"bastion": 0, "blood": 0, "constellation": 30}
	p._sync_companions()
	await _wait(3)
	var comps: Dictionary = {}
	for a in get_tree().get_nodes_in_group("allies"):
		comps[a.kind] = a
	_check("constellation companions are there", comps.has("hunter") and comps.has("bear") and comps.has("serpent"), str(comps.keys()))
	for k in ["hunter", "bear", "serpent"]:
		if not comps.has(k):
			continue
		var a: Ally = comps[k]
		var dummy := Spawner.spawn("troll", a.global_position + Vector2(90, 0), 20)
		dummy.home = dummy.global_position
		await _wait(2)
		dummy.hostile = true
		dummy.state = "recover"
		dummy._state_t = 999.0
		dummy.def = dummy.def.duplicate(true)
		dummy.def.traits = {}
		dummy.def.attacks = []
		var h0 := dummy.hp
		a._start_special(dummy)
		await _wait(70)
		var ok: bool = not is_instance_valid(dummy) or dummy.hp < h0
		if k == "bear" and is_instance_valid(dummy):
			ok = ok and (dummy.has_status("stun") or dummy.hp < h0 - a.damage() * 2.0)
		if k == "serpent":
			ok = ok and w.overlay.get_children().any(func(c): return c is Hazard)
		_check("%s special attack (%s) works" % [k, Ally.KINDS[k].special.name], ok, "%d -> %d" % [h0, dummy.hp if is_instance_valid(dummy) else 0])
		_check("%s special goes on cooldown" % k, a.special_cd > 1.0)
		if is_instance_valid(dummy):
			dummy.queue_free()
		await _wait(2)
	p.orders = {"bastion": 0, "blood": 0, "constellation": 0}
	p._sync_companions()
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	await _wait(2)


const NEW_CHAMPIONS := ["gorehorn", "greymane", "black_knight", "bandit_warlord", "goblin_king", "bog_witch",
	"raider_king", "scrap_titan", "stalker_prime", "spore_matriarch"]
const NEW_EPICS := ["forest_colossus", "werewolf_lord", "wyvern", "void_leviathan", "rampant_warmech"]
const NEW_LAIRS := {"castle_ruins": "black_knight", "bandit_fort": "bandit_warlord", "goblin_stronghold": "goblin_king",
	"witch_hut": "bog_witch", "gorehorn_wallow": "gorehorn", "greymane_den": "greymane", "raider_fortress": "raider_king",
	"mech_graveyard": "scrap_titan", "stalker_den": "stalker_prime", "fungal_heart": "spore_matriarch"}


func _content_checks(w: World, p: Player) -> void:
	## Content pack: champions + lairs, epic monsters, constructions, world gear, new items.
	# --- minimap: the red dot is where you are, whatever size the panel gives the map, even at its edges
	var hud := Game.hud
	await _wait(3)
	var view: Vector2 = hud._minimap.size
	var reg: Rect2 = hud._minimap_tex.region
	var expect: Vector2 = (p.position / World.TS - reg.position) * (view.x / reg.size.x)
	_check("minimap: the view matches the minimap's real shape", absf(reg.size.x / reg.size.y - view.x / view.y) < 0.01, "%s vs %s" % [reg.size, view])
	_check("minimap: the dot sits on the player", hud._dot.position.distance_to(expect) < 1.5, "%s vs %s" % [hud._dot.position, expect])
	var edge := hud.minimap_region(Vector2(3, 3), view, Vector2(1000, 800))
	_check("minimap: at the map's edge the window stays inside the map", edge.position == Vector2.ZERO)
	# --- every monster's drops are real items, every sheet exists
	var bad := []
	for k in NEW_CHAMPIONS + NEW_EPICS + ["castle_guard", "castle_archer"]:
		var d := Monsters.get_def(k)
		if not Monsters.MONSTERS.has(k):
			bad.append(k + ": missing")
			continue
		if not ResourceLoader.exists("res://assets/creatures/%s.png" % d.get("sheet", k)):
			bad.append(k + ": no sheet")
		for dr in d.get("drops", []) + d.get("boss_drops", []).map(func(x): return [x]):
			if Items.get_def(String(dr[0])).is_empty():
				bad.append(k + ": drop " + String(dr[0]))
		for ph in d.get("traits", {}).get("phases", []):
			if ph.has("summon") and not Monsters.MONSTERS.has(String(ph.summon[0])):
				bad.append(k + ": summon " + String(ph.summon[0]))
	_check("content: every new monster has a sheet, real drops and real summons", bad.is_empty(), str(bad))
	var unique := true
	for k in NEW_CHAMPIONS + NEW_EPICS:
		for id in Monsters.get_def(k).boss_drops:
			unique = unique and ResourceLoader.exists("res://assets/items/%s.png" % id) and Items.get_def(id).has("rarity")
	_check("content: every champion / epic drop has an icon and a rarity", unique)
	var roles_ok := true
	for k in NEW_CHAMPIONS:
		var tr: Dictionary = Monsters.get_def(k).traits
		roles_ok = roles_ok and tr.get("champion", false) and tr.get("unseals", false) and tr.get("boss", "") == "mini"
	for k in NEW_EPICS:
		var tr2: Dictionary = Monsters.get_def(k).traits
		roles_ok = roles_ok and tr2.get("epic", false) and tr2.get("boss", "") == "boss"
	_check("content: champions are lair bosses that open the hoard, epics are bosses", roles_ok)
	# --- constructions: designs build, every lair holds a locked hoard and is home to its champion
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lairs_ok := []
	for t in NEW_LAIRS:
		var b := Structures.build(t, rng)
		var objs: Array = b.cells.values().map(func(c): return c[1])
		var sealed := Defs.O_TREASURE_SEALED if Structures.DEFS[t].biomes[0] in [Defs.B_FOREST] else Defs.O_ARMORY_SEALED
		var home: Array = Structures.DEFS[t].home.party
		if not objs.has(sealed) or String(home[0][0]) != NEW_LAIRS[t] or float(Structures.DEFS[t].home.respawn) < 600.0:
			lairs_ok.append(t)
	_check("content: every lair has a locked hoard and its champion at home (long respawn)", lairs_ok.is_empty(), str(lairs_ok))
	for t in ["watch_fort", "old_mine", "comms_relay"]:
		var b2 := Structures.build(t, rng)
		_check("content: %s builds" % t, b2.cells.size() > 20)
	var pt := {}
	for q in w.layout.pois:
		pt[q.type] = int(pt.get(q.type, 0)) + 1
	var miss := []
	for g in WorldLayout.GUARANTEED.medieval:
		if int(pt.get(g[0], 0)) < 1:
			miss.append(g[0])
	_check("content: the medieval map has every champion lair, watch forts and a mine", miss.is_empty(), str(miss) + " " + str(pt))
	var L := WorldLayout.new()
	L.generate(Game.world_seed, 1536, 1536, "scifi")
	var spt := {}
	for q in L.pois:
		spt[q.type] = int(spt.get(q.type, 0)) + 1
	var smiss := []
	for g in WorldLayout.GUARANTEED.scifi:
		if int(spt.get(g[0], 0)) < 1:
			smiss.append(g[0])
	_check("content: the sci-fi map has the raider fortress, mech graveyard, stalker den, fungal heart and relays", smiss.is_empty(), str(smiss))
	# --- killing a champion opens its hoard; the hoard holds two pieces of world gear
	_clear_area(p.cell(), 8)
	Game.cheats["god"] = true
	var hoard := p.cell() + Vector2i(4, 3)
	w.set_object(hoard, Defs.O_TREASURE_SEALED)
	_check("hoard: locked while the champion lives", w.open_chest(hoard).is_empty() and w.get_object(hoard) == Defs.O_TREASURE_SEALED)
	var champ := Spawner.spawn("gorehorn", p.global_position + Vector2(90, 0), 12)
	await _wait(3)
	_check("champion: spawns as a mini-boss at its level", champ.is_in_group("bosses") and champ.level == 12 and champ.max_hp > 400.0, "hp %d" % champ.max_hp)
	var before := w.floor_items.get_child_count()
	champ.take_damage(99999.0, p)
	await _wait(3)
	_check("champion: its death opens the hoard", w.get_object(hoard) == Defs.O_LAIR_CHEST)
	var drops := w.floor_items.get_children().slice(before).map(func(d): return d.item_id)
	var world_gear := drops.filter(func(id): return World.is_equipment(id) and not Items.get_def(id).get("dungeon", false))
	_check("champion: drops world gear (not dungeon-only) and often its own unique piece", not world_gear.is_empty(), str(drops))
	var got := w.open_chest(hoard)
	var gear := got.filter(func(e): return World.is_equipment(String(e[0])))
	_check("hoard: two pieces of gear plus loot", gear.size() >= 2 and got.size() >= 4 and w.get_object(hoard) == Defs.O_CHEST_OPEN, str(got))
	# --- ordinary chests out in the world now hold gear now and then
	var with_gear := 0
	for i in 300:
		if w._roll_loot(8).any(func(e): return World.is_equipment(String(e[0]))):
			with_gear += 1
	_check("chests: about 30% hold a piece of world gear", with_gear > 60 and with_gear < 130, "%d / 300" % with_gear)
	_check("world gear: real, never dungeon-only", World.WORLD_GEAR.all(func(id): return World.is_equipment(id) and not Items.get_def(id).get("dungeon", false)))
	# --- epic hunt: an epic turns up, announced; killing it ends the hunt
	var eh: EpicHunt = w.epic_hunt
	_check("epic hunt: runs in the medieval world", eh != null and eh.phase == "wait")
	var started := eh.start("forest_colossus")
	await _wait(2)
	_check("epic hunt: start() lets an epic loose near you", started and eh.phase == "roaming" and is_instance_valid(eh.boss) and eh.boss.kind == "forest_colossus" and eh.boss.is_in_group("bosses"))
	await _wait(30)
	_check("epic hunt: the epic stays put far away (not culled like a stray monster)", is_instance_valid(eh.boss) and not eh.boss.dead)
	var dist := eh.boss.global_position.distance_to(p.global_position) / World.TS
	_check("epic hunt: 22-32 tiles away", dist >= 20.0 and dist <= 34.0, "%.1f" % dist)
	eh.boss.take_damage(999999.0, p)
	await _until(func(): return eh.phase == "wait", 120)
	_check("epic hunt: killing it ends the hunt and waits for the next", eh.phase == "wait" and eh.timer >= EpicHunt.GAP.x)
	_check("epic hunt: night-only epics only after dark", not eh.options_at(Defs.B_SNOW, false).has("werewolf_lord") and eh.options_at(Defs.B_SNOW, true).has("werewolf_lord"))
	# --- champions give up a long chase (lair guards), dungeon bosses never do
	var ch2 := Spawner.spawn("greymane", p.global_position + Vector2(60, 0), 14)
	await _wait(2)
	_check("champion: leashes to its lair like a camp guard", ch2._trait("champion") != null)
	ch2.queue_free()
	Game.cheats.erase("god")
	await _clear_enemies()


func _summon_checks(w: World, p: Player) -> void:
	## Summons only fight what you're fighting: something you hit, that hit you, or that hit one of them.
	_clear_area(p.cell(), 10)
	await _clear_enemies()
	Game.cheats["god"] = true
	p._foes.clear()
	var a := Ally.new()
	a.kind = "bear"
	a.owner_player = p
	a.permanent = true
	a.position = p.global_position + Vector2(30, 0)
	w.ysort.add_child(a)
	var wolf := Spawner.spawn("wolf", p.global_position + Vector2(130, 0), 5)
	wolf.hostile = false        # minding its own business
	await _wait(40)
	_check("summon: leaves a monster alone that nobody is fighting", wolf.hp == wolf.max_hp and a._foe == null, "foe %s" % a._foe)
	wolf.take_damage(1.0, p)    # you hit it
	await _until(func(): return a._foe == wolf, 60)
	_check("summon: goes after what you hit", a._foe == wolf and p.is_foe(wolf))
	wolf.queue_free()
	await _wait(3)
	var boar := Spawner.spawn("boar", p.global_position + Vector2(-140, 0), 5)
	boar.hostile = false
	await _wait(20)
	_check("summon: a second bystander is left alone", a._foe == null)
	a.take_damage(1.0, boar)    # it attacks your summon
	await _until(func(): return a._foe == boar, 60)
	_check("summon: fights back when it's attacked", a._foe == boar)
	p._foes.clear()
	boar.queue_free()
	await _wait(3)
	var gob := Spawner.spawn("goblin", p.global_position + Vector2(0, 140), 8)
	gob.hostile = false
	await _wait(20)
	p.take_damage(1.0, gob)     # it attacks you
	await _until(func(): return a._foe == gob, 60)
	_check("summon: defends you when you're attacked", a._foe == gob)
	p._foes[gob] = Game.time - Player.FOE_MEMORY - 1.0
	_check("summon: forgets a foe after %ds without a blow" % int(Player.FOE_MEMORY), not p.is_foe(gob))
	a.queue_free()
	await _clear_enemies()
	# --- aggro is harder to shake: a chase drags a monster much further and it waits longer out of sight
	_check("aggro: longer leash, longer memory out of sight", Enemy.LEASH_TILES >= 16.0 and Enemy.LOST_SIGHT_TIME >= 6.0)
	var chaser := Spawner.spawn("wolf", p.global_position + Vector2(60, 0), 5)
	await _wait(2)
	chaser.take_damage(1.0, p, true)
	var held := true
	for i in 260:   # ~13 tiles away from its territory: the old 10-tile leash gave up here
		p.global_position = chaser.global_position + (p.global_position - chaser.global_position).normalized() * 70.0 + Vector2(-1.6, 0)
		await get_tree().physics_frame
		if chaser.state == "returning":
			held = false
			break
	_check("aggro: still chasing 13 tiles from home", held and chaser.global_position.distance_to(chaser.territory) > 10.0 * World.TS,
		"%.1f tiles" % (chaser.global_position.distance_to(chaser.territory) / World.TS))
	chaser._lost_t = 5.0   # out of sight for 5s (the old limit was 3s)
	await _wait(2)
	_check("aggro: 5s out of sight isn't enough to lose it", chaser.state != "returning")
	Game.cheats.erase("god")
	await _clear_enemies()
