extends Node
## Automated 2v2 test: four copies on this computer.
##   --nettest2=host   defender 1: runs the defenders' isle, places a core
##   --nettest2=d2     defender 2: plays on the host's isle as a guest
##   --nettest2=a1     attacker 1 (joins first = the captain): runs the attackers' isle
##   --nettest2=a2     attacker 2: plays on a1's isle, then both raid the host
## The raiders arrive, attacker 1 breaks the core (right click, 2 x 15s) and the attackers win.

const PORT := Net.PORT   # the host goes through the real menu, which uses the game port
var side := ""
var mode := "core"   # core / deaths
var _kill_t := 0.0
var _t := 0.0
var _phase_seen := {}
var _ok := {}
var _buffed := false
var _start_pos := Vector2.INF
var _moved := false
var _click_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ntmode="):
			mode = a.substr(9)
		if a.begins_with("--nettest2="):
			side = a.substr(11)
	await get_tree().create_timer(1.0).timeout
	if side == "host":   # through the real menu: Host 2v2 screen, roster, start button, class pick
		var menu := MainMenu.new()
		Game.hud.add_child(menu)
		menu._host("2v2")
		menu._prep.step = 0.01
		menu._prep.min_value = 0.01
		menu._prep.value = 0.2   # 12 s
		menu._world.select(1)    # both islands medieval
		menu.cfg_override = {"stage": 4.0, "raid": 120.0}
		Net.roster_changed.connect(func():
			print("NETTEST2 host: roster ", Net.roster)
			if Net.roster_full() and not _ok.has("started"):
				_ok["started"] = true
				_ok["lobby_lists_teams"] = is_instance_valid(menu._roster) and menu._roster.text.contains("(2/2)")
				_ok["start_button_unlocked"] = is_instance_valid(menu._start) and not menu._start.disabled
				await get_tree().create_timer(0.5).timeout
				menu._start_match()
				await get_tree().create_timer(0.5).timeout
				for cs in Game.hud.get_children():   # the class screen after Start: pick a class
					if cs is ClassSelect:
						cs._pick("knight")
						_ok["picked_class"] = true)
		return
	var delay := {"a1": 0.0, "d2": 1.0, "a2": 2.0}
	await get_tree().create_timer(float(delay.get(side, 0.0))).timeout
	var team := "defender" if side == "d2" else "attacker"
	print("NETTEST2 %s: join %s %s" % [side, team, Net.join("127.0.0.1", PORT, "2v2", team)])


func _process(delta: float) -> void:
	_t += delta
	if _t > 200.0:
		print("NETTEST2 TIMEOUT ", side, " phase=", Game.match_mgr.phase if Game.match_mgr else "?", " checks=", _ok)
		get_tree().quit(1)
		return
	var mm: MatchManager = Game.match_mgr
	if mm == null or mm.phase == "lobby":
		return
	if not _phase_seen.has(mm.phase):
		_phase_seen[mm.phase] = true
		print("NETTEST2 %s: phase %s (role %s)" % [side, mm.phase, mm.role])
	if mm.phase == "over":
		if not _ok.has("done"):
			_ok["done"] = true
			print("NETTEST2 %s RESULT checks=%s" % [side, _ok])
			get_tree().create_timer(1.0).timeout.connect(func(): get_tree().quit(0))
		return
	match side:
		"host":
			_host_tick(mm)
			if mode == "deaths":
				_deaths_tick(mm)
		"d2": _d2_tick(mm)
		"a1": _a1_tick(mm)
		"a2": _a2_tick(mm)


func _host_tick(mm: MatchManager) -> void:
	var w := Game.world
	var p := Game.player
	_ok["role"] = mm.role
	if mm.phase == "prep" and mm.core_cell.x < -9999:
		var c := p.cell() + Vector2i(3, 0)
		for y in range(-3, 4):
			for x in range(-3, 4):
				w.set_object(c + Vector2i(x, y), 0)
				if not Defs.ground(w.get_ground(c + Vector2i(x, y))).walk:
					w.set_ground(c + Vector2i(x, y), Defs.G_GRASS)
		p.inventory.remove("core", 1)
		w.place(c, Items.get_def("core"))
		_ok["core_placed"] = mm.core_cell == c
		p.global_position = w.cell_pos(c + Vector2i(-2, 0))
		Game.cheats["god"] = true
	var d2s: Array = Net.guests.values().filter(func(g): return is_instance_valid(g) and g.team == "player")
	if mm.phase == "prep" and not d2s.is_empty():
		_ok["d2_on_my_isle"] = true
	if mm.phase in ["staging", "raid"]:
		_ok["raiders"] = mm.raiders.size()
		_ok["raider_teams"] = mm.raiders.map(func(r): return r.team)
		_ok["defenders"] = mm.defenders().size()
	if mm.raiders.size() == 2 and not _buffed:
		_buffed = true
		for r in mm.raiders:
			r.level = 60
			r._apply_level_stats()
			r.hp = r.max_hp
			r.inventory.slots[Player.SLOT_WEAPON] = {"id": "huge_club", "count": 1}
		for d in mm.defenders():   # keep the defenders out of the way: we test the 2v2 flow
			d.global_position = mm.base_center + Vector2(0, 160)
	if mm.core_break_t > 0.0 or mm.core_phase > 0:
		_ok["core_break_progress"] = maxf(float(_ok.get("core_break_progress", 0.0)), mm.core_phase * MatchManager.CORE_BREAK_PHASE + mm.core_break_t)


func _d2_tick(mm: MatchManager) -> void:
	_ok["role"] = mm.role
	if mm.phase == "prep" and Net.in_raid_view:
		_ok["on_host_isle"] = Net.owner_id == 1
		_ok["team"] = Game.player.team
		if Net.view != null:
			for id in Net.view._puppets:
				var pup = Net.view._puppets[id]
				if is_instance_valid(pup) and pup.is_player and pup.team == Game.player.team:
					_ok["sees_teammate"] = true
		_try_move("d2_moves")
		if mm.core_cell.x < -9999 and Game.world:
			for c in Game.world.edited:
				if Game.world.get_object(c) == Defs.O_CORE:
					_ok["sees_core"] = true


func _a1_tick(mm: MatchManager) -> void:
	_ok["role"] = mm.role
	_ok["captain"] = Net.captain() == Net.my_id()
	if mm.phase == "prep" and not Net.guests.is_empty():
		_ok["a2_on_my_isle"] = true
	if mm.phase in ["staging", "raid"] and Net.in_raid_view:
		_ok["on_host_isle"] = Net.owner_id == 1
		_ok["guests_released"] = Net.guests.is_empty()
	if mm.phase == "raid" and Net.in_raid_view and mode == "core":
		_click_t -= get_process_delta_time()
		if _click_t <= 0.0:
			_click_t = 1.0
			Game.player.right_click(Game.world.cell_pos(mm.core_cell), false)
			_ok["sent_input"] = true


func _a2_tick(mm: MatchManager) -> void:
	_ok["role"] = mm.role
	if mm.phase == "prep" and Net.in_raid_view:
		_ok["on_captain_isle"] = Net.owner_id == Net.captain() and Net.owner_id != 1
		if Net.view != null and Net.view._puppets.size() > 0:
			_ok["sees_puppets_prep"] = true
		_try_move("a2_moves")
	if mm.phase in ["staging", "raid"] and Net.in_raid_view:
		_ok["on_host_isle"] = Net.owner_id == 1
		_ok["world_has_core"] = Game.world.get_object(mm.core_cell) == Defs.O_CORE or _ok.get("world_has_core", false)
		if Game.player.max_hp > 500.0:
			_ok["host_state_arrives"] = true


func _try_move(key: String) -> void:
	var p := Game.player
	if _start_pos == Vector2.INF:
		if _t > 3.0 and p.max_hp > 0.0:
			_start_pos = p.global_position
			p.right_click(p.global_position + Vector2(90, 0), false)
		return
	if p.global_position.distance_to(_start_pos) > 40.0:
		_ok[key] = true


func _deaths_tick(mm: MatchManager) -> void:
	## Host, mode deaths: raider 1 dies 3 times (the match goes on), defender 2 dies twice (waits grow),
	## then raider 2 dies 3 times: the defenders win.
	if mm.phase != "raid" or mm.raiders.size() < 2:
		return
	_kill_t -= get_process_delta_time()
	if _kill_t > 0.0:
		return
	_kill_t = 0.6
	var r1: Player = mm.raiders[0]
	var r2: Player = mm.raiders[1]
	if int(mm.raider_lives.get(r1, 0)) > 0:
		if not r1.dead:
			r1.take_damage(99999.0, Game.player)
		return
	if not _ok.has("r1_out_match_goes_on"):
		_ok["r1_out_match_goes_on"] = mm.phase == "raid" and mm.lives == MatchManager.ATTACKER_LIVES
	var d2s: Array = Net.guests.values().filter(func(g): return is_instance_valid(g) and g.team == "player")
	if not _ok.has("d2_waits") and not d2s.is_empty():
		var d: Player = d2s[0]
		d.take_damage(99999.0, null)
		var w1 := d._respawn_t
		d._respawn()
		d.take_damage(99999.0, null)
		var w2 := d._respawn_t
		d._respawn()
		_ok["d2_waits"] = [w1, w2]
		return
	if not r2.dead:
		r2.take_damage(99999.0, Game.player)
