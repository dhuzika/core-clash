extends Node
## Automated 1v1 test: run one copy with --nettest=host and one with --nettest=client.
## The host defends a core with an arrow tower; the client's raider walks over and breaks it (right click, 2 x 15s).

const PORT := 7788
var side := ""
var mode := "core"      # core / deaths / timeout / pvp
var _pvp_start := {}
var _kill_t := 0.0
var _t := 0.0
var _phase_seen := {}
var _buffed := false
var _ok := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nettest="):
			side = a.substr(10)
		if a.begins_with("--ntmode="):
			mode = a.substr(9)
	await get_tree().create_timer(1.0).timeout
	if side == "host":
		print("NETTEST host: ", Net.host(PORT))
		Net.connected.connect(func():
			print("NETTEST host: client connected")
			await get_tree().create_timer(0.5).timeout
			Net.start_match({"prep": 3.0, "stage": 3.0, "raid": 8.0 if mode == "timeout" else 90.0}))
	else:
		print("NETTEST client: ", Net.join("127.0.0.1", PORT))


func _process(delta: float) -> void:
	_t += delta
	if _t > 160.0:
		print("NETTEST TIMEOUT ", side, " phase=", Game.match_mgr.phase if Game.match_mgr else "?")
		get_tree().quit(1)
		return
	var mm: MatchManager = Game.match_mgr
	if mm == null or mm.phase == "lobby":
		return
	if not _phase_seen.has(mm.phase):
		_phase_seen[mm.phase] = true
		print("NETTEST %s: phase %s" % [side, mm.phase])
	if mm.phase == "over":
		if not _ok.has("done"):
			_ok["done"] = true
			print("NETTEST %s RESULT checks=%s" % [side, _ok])
			get_tree().create_timer(1.0).timeout.connect(func(): get_tree().quit(0))
		return
	if side == "host":
		_host_tick(mm)
	else:
		_client_tick(mm)


func _host_tick(mm: MatchManager) -> void:
	var w := Game.world
	var p := Game.player
	if mm.phase == "prep" and mm.core_cell.x < -9999:
		var c := p.cell() + Vector2i(3, 0)
		for y in range(-3, 4):
			for x in range(-3, 4):
				w.set_object(c + Vector2i(x, y), 0)
				if not Defs.ground(w.get_ground(c + Vector2i(x, y))).walk:
					w.set_ground(c + Vector2i(x, y), Defs.G_GRASS)
		p.inventory.remove("core", 1)
		w.place(c, Items.get_def("core"))
		w.place(c + Vector2i(0, 2), Items.get_def("arrow_tower"))
		_ok["core_placed"] = mm.core_cell == c
		p.global_position = w.cell_pos(c + Vector2i(-2, 0))
		if not mode.begins_with("pvp"):
			Game.cheats["god"] = true   # keep the defender standing; we test the raid itself
	if mm.raider != null and not _buffed:
		_buffed = true
		var r := mm.raider
		r.level = 60
		r._apply_level_stats()
		r.hp = r.max_hp
		if not mode.begins_with("pvp"):
			r.inventory.slots[Player.SLOT_WEAPON] = {"id": "huge_club", "count": 1}
		_ok["raider_class"] = r.char_class
		_ok["raider_kit"] = r.kit.get_script().get_global_name() if r.kit != null else "none"
		_ok["mercs_arrived"] = get_tree().get_nodes_in_group("allies").filter(func(a): return a.team == "raider" and a.kind.begins_with("merc")).size()
		_ok["raider_spawned"] = r.team == "raider" and r.remote
	if mode.begins_with("pvp") and mm.phase == "raid" and mm.raider != null and is_instance_valid(mm.raider):
		var r := mm.raider
		if _pvp_start.is_empty():
			p.global_position = r.global_position + Vector2(60, 0)   # walk up to the raider
			_pvp_start = {"p": p.hp, "r": r.hp}
			p.right_click(r.global_position, false)
			_ok["defender_targets_raider"] = p.target == r
		elif p.target == null and not r.dead:
			p.right_click(r.global_position, false)
		if r.hp < float(_pvp_start.r) or r.dead:
			_ok["defender_hurts_raider"] = true
		if p.hp < float(_pvp_start.p) or p.dead:
			_ok["raider_hurts_defender"] = true
		if r.target == p:
			_ok["raider_targets_defender"] = true
		if _ok.has("defender_hurts_raider") and _ok.has("raider_hurts_defender") and not _ok.has("pvp_ok"):
			_ok["pvp_ok"] = true
			mm.finish("defender", "pvp test done")
	if mode == "deaths" and mm.phase == "raid" and mm.raider != null and is_instance_valid(mm.raider):
		_kill_t -= get_process_delta_time()
		if _kill_t <= 0.0 and not mm.raider.dead:
			_kill_t = 1.0
			mm.raider.take_damage(99999.0, Game.player)
			_ok["raider_deaths"] = 3 - mm.lives
		# the defender dies too: respawn waits grow
		if not _ok.has("defender_waits"):
			Game.cheats.erase("god")
			p.take_damage(99999.0, null)
			var w1 := p._respawn_t
			p._respawn()
			p.take_damage(99999.0, null)
			var w2 := p._respawn_t
			p._respawn()
			Game.cheats["god"] = true
			_ok["defender_waits"] = [w1, w2]
	if mm.raider != null and is_instance_valid(mm.raider):
		if mm.raider._action.get("type", "") == "break_core":
			_ok["raider_breaks_core"] = true
		if mm.core_break_t > 0.0 or mm.core_phase > 0:
			_ok["core_break_progress"] = maxf(float(_ok.get("core_break_progress", 0.0)), mm.core_phase * MatchManager.CORE_BREAK_PHASE + mm.core_break_t)


var _click_t := 0.0


func _client_tick(mm: MatchManager) -> void:
	var p := Game.player
	var want_cls := "mage" if mode == "pvpmage" else "archer"
	if mode.begins_with("pvp") and mm.phase == "prep" and p.char_class != want_cls and not Net.in_raid_view:
		p.become_class(want_cls)   # archer: the case that failed in a real match; mage: the newest class
		p.inventory.add("merc_brute_contract", 1)
		p.inventory.add("merc_sapper_contract", 1)
		p.inventory.add("spyglass", 1)
	if mode.begins_with("pvp") and mm.phase == "prep" and not _ok.has("scout_sent") and _t > 4.0:
		_ok["scout_sent"] = true
		p.use_slot(p.inventory.bag_indices().filter(func(i): return p.inventory.slots[i] != null and p.inventory.slots[i]["id"] == "spyglass")[0])
	if not mm.last_scout.is_empty():
		_ok["scout_report"] = mm.last_scout.core
	if not Net.in_raid_view:
		return
	var w := Game.world
	_ok["world_has_core"] = w.get_object(mm.core_cell) == Defs.O_CORE or _ok.get("world_has_core", false)
	if Net.view != null and Net.view._puppets.size() > 0:
		_ok["sees_puppets"] = true
	if p.max_hp > 500.0:
		_ok["host_state_arrives"] = true
	if mm.phase == "raid" and mode.begins_with("pvp") and Net.view != null:
		_click_t -= get_process_delta_time()
		if _click_t <= 0.0:
			_click_t = 0.5
			for id in Net.view._puppets:   # click the defender's figure on our screen
				var pup = Net.view._puppets[id]
				if is_instance_valid(pup) and pup.team == "player" and pup.visible:
					var ev := InputEventMouseButton.new()
					ev.button_index = MOUSE_BUTTON_RIGHT
					ev.pressed = true
					var pid: int = Net.view.puppet_at(pup.position)
					_ok["client_finds_defender"] = pid == id
					Game.player._net("attack_id", [pid])
					if mode == "pvpmage":   # and a spell at them
						Game.player.cooldowns[0] = 0.0
						Game.player.cast(0, pup.position)
						_ok["spell_sent"] = true
					break
	if mm.phase == "raid" and mode == "core":
		_click_t -= get_process_delta_time()
		if _click_t <= 0.0:
			_click_t = 1.0
			p.right_click(w.cell_pos(mm.core_cell), false)
			_ok["sent_input"] = true
