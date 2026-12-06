extends Node
## Net (autoload): the LAN connection for a 1v1 / 2v2 and every message between the computers.
##
## The DEFENDER hosts (peer 1). Each computer runs at most one world ("isle"):
##   1v1  During prep each computer plays its own world; only the clock is shared.
##        When staging starts, the attacker's character is sent to the host and appears in the
##        defender's world; the attacker's screen then shows that world (NetView) and their keys
##        and clicks are sent to the host as commands.
##   2v2  Two isles. The host runs the defenders' isle; defender 2 plays on it from the start, as a
##        GUEST (the same way the 1v1 raider plays the defender's world). The first attacker to
##        join (the "captain") runs the attackers' isle and attacker 2 is a guest there. When prep
##        ends both attackers are sent to the host's isle, exactly like the 1v1 raider.
##
## Whoever runs a world streams it to its guests (snapshots, the guest's own state, effects, map
## edits) and executes their input. Guest <-> captain traffic goes through the host (server relay).
##
## Works over any LAN, including Radmin VPN / Hamachi (they make a virtual LAN). Port 7777 UDP.

signal connected
signal disconnected
signal status_changed(text: String)
signal roster_changed

const PORT := 7777
const SNAP_RATE := 25.0
const INPUT_METHODS := ["right_click", "left_click", "cast", "use_slot", "select_item", "set_loadout", "learn_skill",
	"upgrade_skill", "add_order_point", "attack_move", "stop_all", "toggle_mount", "jump", "craft_recipe", "cancel_all", "attack_id", "quick_potion", "choose_element", "drink_all_potions", "swap_slots"]

var peer: ENetMultiplayerPeer
var is_host := false
var other_id := 0             # 1v1: the other computer. On a client this is always the host (1).
var mode := "1v1"             # "1v1" / "2v2"
var roster := {}              # 2v2: peer id -> "defender" / "attacker" (the host is 1: "defender")
var wanted_team := ""         # 2v2 client: the team asked for when joining
var in_raid_view := false     # this computer shows a world another computer runs (guest / raider)
var view: Node = null         # NetView, while in_raid_view
var owner_id := 1             # guest: the computer that runs the world we see (input goes there)
var guests := {}              # world owner: peer id -> remote Player playing in our world
var isle_ready := false       # world owner (2v2): our class is picked, guests can come in
var _pending := []            # world owner (2v2): [peer, state] waiting for isle_ready
var _snap_t := 0.0
var _full_t := 0.0
var _fx: Array = []
var _mouse_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): status_changed.emit("Connected! Waiting for the host to start..."))
	multiplayer.connection_failed.connect(func(): status_changed.emit("Couldn't connect. Check the IP, and that the host's firewall allows port %d." % PORT))
	multiplayer.server_disconnected.connect(_on_peer_disconnected.bind(1))


func active() -> bool:
	return peer != null


func my_id() -> int:
	return multiplayer.get_unique_id() if active() else 1


func host(port: int = PORT, m: String = "1v1") -> String:
	mode = m
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 3 if m == "2v2" else 1)
	if err != OK:
		peer = null
		return "Couldn't open port %d (error %d). Is another copy of the game running?" % [port, err]
	multiplayer.multiplayer_peer = peer
	is_host = true
	roster = {1: "defender"}
	Game.net = self
	return ""


func join(ip: String, port: int = PORT, m: String = "1v1", team: String = "") -> String:
	mode = m
	wanted_team = team
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		peer = null
		return "Couldn't start connecting (error %d)." % err
	multiplayer.multiplayer_peer = peer
	is_host = false
	Game.net = self
	return ""


func ping_ms() -> int:
	## Round trip to the host (or, on the host, to the first other computer), in milliseconds (0 if unknown).
	if peer == null:
		return 0
	var to := 1 if not is_host else other_id
	if to == 0:
		return 0
	var pp := peer.get_peer(to)
	return int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if pp else 0


func leave() -> void:
	if peer:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = null
	roster = {}


static func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
			out.append(a)
	out.sort_custom(func(x, y): return x.begins_with("26.") and not y.begins_with("26."))   # Radmin first
	return out


func _on_peer_connected(id: int) -> void:
	if not is_host:
		if id != 1:
			return   # another client (the server tells us about them): not our business
		other_id = 1
		connected.emit()
		status_changed.emit("Connected!")
		if mode == "2v2":
			_rpc_request_team.rpc_id(1, wanted_team)
		return
	if other_id == 0:
		other_id = id
	if mode == "2v2":
		status_changed.emit("A player connected (choosing a team)...")
		return
	connected.emit()
	status_changed.emit("Your friend connected!")


func _on_peer_disconnected(id: int) -> void:
	if is_host and mode == "2v2":
		var team := String(roster.get(id, ""))
		roster.erase(id)
		guests.erase(id)
		_rpc_roster.rpc(roster)
		roster_changed.emit()
		var mm = Game.match_mgr
		if mm and mm.phase != "over" and mm.phase != "lobby" and team != "":
			mm.finish("attacker" if team == "defender" else "defender", "A %s left the match." % team)
		return
	if not is_host and id != 1:
		return
	disconnected.emit()
	if Game.match_mgr and Game.match_mgr.phase != "over" and Game.match_mgr.phase != "lobby":
		Game.match_mgr.finish("you", "Your opponent disconnected." if mode == "1v1" else "The host disconnected.")


# ================================================================ 2v2 lobby: teams
@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_team(team: String) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	var want := 1 if team == "defender" else 2   # besides the host: 1 defender, 2 attackers
	var have := 0
	for p in roster:
		if p != 1 and roster[p] == team:
			have += 1
	if (Game.match_mgr and Game.match_mgr.phase != "lobby") or not team in ["defender", "attacker"] or have >= want:
		_rpc_team_denied.rpc_id(id, "That team is full (2v2: you + 1 defender against 2 attackers)." if have >= want else "The match already started.")
		return
	roster[id] = team
	_rpc_roster.rpc(roster)
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_team_denied(why: String) -> void:
	status_changed.emit(why)


@rpc("authority", "call_local", "reliable")
func _rpc_roster(r: Dictionary) -> void:
	roster = r
	roster_changed.emit()
	if not is_host and roster.has(my_id()):
		status_changed.emit("You're on the %s team. Waiting for the host to start..." % ("DEFENDER" if roster[my_id()] == "defender" else "ATTACKER"))


func roster_full() -> bool:
	var d := 0
	var a := 0
	for p in roster:
		if p == 1:
			continue
		if roster[p] == "defender":
			d += 1
		else:
			a += 1
	return d == 1 and a == 2


func attackers() -> Array:
	## In the order they joined (the roster keeps it, also when it's sent over the network).
	var out := []
	for p in roster:
		if roster[p] == "attacker":
			out.append(int(p))
	return out


func captain() -> int:
	## 2v2: the attacker whose computer runs the attackers' isle (the first to join).
	var a := attackers()
	return a[0] if not a.is_empty() else 0


func isle_owner_of(id: int) -> int:
	## 2v2: which computer runs the isle this player plays on during prep.
	if String(roster.get(id, "defender")) == "attacker":
		return captain()
	return 1


func team_of(id: int) -> String:
	return String(roster.get(id, ""))


# ================================================================ match setup
func start_match(cfg: Dictionary) -> void:
	## Host: tell everyone to begin (the host is the defender).
	cfg["mode"] = mode
	if mode == "2v2":
		cfg["roster"] = roster
	_rpc_start.rpc(cfg)


@rpc("authority", "call_local", "reliable")
func _rpc_start(cfg: Dictionary) -> void:
	mode = String(cfg.get("mode", "1v1"))
	if cfg.has("roster"):
		roster = cfg.roster
	Game.match_mgr.begin(cfg, is_host)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_phase(info: Dictionary) -> void:
	if Game.match_mgr:
		Game.match_mgr.apply_info(info)


func send_phase(info: Dictionary) -> void:
	if active() and is_host and (other_id != 0 or mode == "2v2"):
		_rpc_phase.rpc(info)


# ================================================================ 2v2 prep: joining your team's isle
func join_isle() -> void:
	## Guest (defender 2 / attacker 2): our class is picked — bring the character to our team's isle.
	var to := isle_owner_of(my_id())
	if to == 0 or to == my_id():
		return
	owner_id = to
	_rpc_join_isle.rpc_id(to, Game.player.export_state())
	Game.message("Joining your teammate's island...", Color(0.7, 0.9, 1))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_join_isle(state: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if isle_owner_of(id) != my_id():
		return
	if not isle_ready:
		_pending.append([id, state])
		return
	_add_isle_guest(id, state)


func set_isle_ready() -> void:
	## World owner: our class is picked (our world won't be replaced any more): let the guests in.
	isle_ready = true
	for e in _pending:
		_add_isle_guest(int(e[0]), e[1])
	_pending.clear()


func _add_isle_guest(id: int, state: Dictionary) -> void:
	var w := Game.world
	var me := Game.player
	var r := Player.new()
	r.remote = true
	r.peer_id = id
	r.team = me.team
	r.name = "Guest%d" % id
	var spot := me.global_position + Vector2(40, 0)
	for k in 12:
		var at := me.global_position + Vector2.from_angle(TAU * k / 12.0) * 40.0
		if w.is_walkable_static(w.world_to_cell(at)):
			spot = at
			break
	r.global_position = spot
	w.ysort.add_child(r)
	r.import_state(state)
	r.hp = r.max_hp
	r.display_name = "Defender 2" if team_of(id) == "defender" else "Attacker 2"
	r.respawn_point = w.cell_pos(w.spawn_cell)
	guests[id] = r
	_rpc_enter_isle.rpc_id(id, Game.world_seed, _edits(), {"pos": spot, "owners": w.owners, "kind": w.kind, "team": r.team,
		"t": Game.match_mgr.time_left if Game.match_mgr else 0.0})
	me.msg("Your teammate joined your island.", Color(0.6, 0.9, 1))


func _edits() -> Array:
	var w := Game.world
	var edits := []
	for c in w.edited:
		edits.append([c, w.get_ground(c), w.get_object(c)])
	return edits


@rpc("any_peer", "call_remote", "reliable")
func _rpc_enter_isle(seed_v: int, edits: Array, info: Dictionary) -> void:
	var from := multiplayer.get_remote_sender_id()
	if from != isle_owner_of(my_id()):
		return
	owner_id = from
	Game.match_mgr.enter_isle(seed_v, edits, info)
	in_raid_view = true


func release_guests() -> void:
	## World owner: our guests leave (staging: the attackers' captain hands its guest to the host).
	for id in guests.keys():
		var g = guests[id]
		if is_instance_valid(g):
			g.queue_free()
	guests.clear()


# ================================================================ staging: the raiders go to the host
@rpc("authority", "call_remote", "reliable")
func _rpc_request_raider() -> void:
	## Host -> attacker (2v2: the captain): send your character over, staging begins.
	_rpc_submit_raider.rpc_id(1, Game.player.export_state(), my_id())
	for id in guests.keys():   # 2v2: our guest's character lives on our computer: send it too
		if is_instance_valid(guests[id]):
			_rpc_submit_raider.rpc_id(1, guests[id].export_state(), int(id))
	release_guests()


func request_raider() -> void:
	if mode == "2v2":
		var c := captain()
		if c != 0:
			_rpc_request_raider.rpc_id(c)
	else:
		_rpc_request_raider.rpc_id(other_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_raider(state: Dictionary, as_peer: int) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not is_host or Game.match_mgr == null:
		return
	if mode == "2v2" and from != captain():
		return
	Game.match_mgr.spawn_raider(state, as_peer if mode == "2v2" else from)


func request_scout(for_peer: int = 0) -> void:
	## Attacker: ask the host for a scout report (for_peer: 2v2, our guest used the spyglass on our isle).
	if active() and not is_host:
		_rpc_request_scout.rpc_id(1, for_peer)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_scout(for_peer: int) -> void:
	if is_host and Game.match_mgr:
		var to := for_peer if for_peer != 0 and roster.has(for_peer) else multiplayer.get_remote_sender_id()
		_rpc_scout_report.rpc_id(to, Game.match_mgr.scout_report())
		Game.message("You feel watched... (an attacker scouted your base)", Color(1, 0.7, 0.5))


@rpc("authority", "call_remote", "reliable", 1)
func _rpc_scout_report(rep: Dictionary) -> void:
	if Game.match_mgr:
		Game.match_mgr.show_scout(rep)


func send_world(to: int, seed_v: int, edits: Array, info: Dictionary) -> void:
	_rpc_enter_world.rpc_id(to, seed_v, edits, info)


@rpc("authority", "call_remote", "reliable")
func _rpc_enter_world(seed_v: int, edits: Array, info: Dictionary) -> void:
	## Attacker: load the defender's world (same seed = same map) and apply their changes.
	owner_id = 1
	Game.match_mgr.enter_defender_world(seed_v, edits, info)
	in_raid_view = true


@rpc("authority", "call_remote", "reliable")
func _rpc_game_over(winner_role: String, reason: String) -> void:
	if Game.match_mgr:
		Game.match_mgr.show_end(winner_role, reason)


func send_game_over(winner_role: String, reason: String) -> void:
	if active() and is_host:
		_rpc_game_over.rpc(winner_role, reason)


# ================================================================ world owner -> guests
func send_message(to: int, text: String, col: Color) -> void:
	if active() and to != 0:
		_rpc_message.rpc_id(to, text, col)


@rpc("any_peer", "call_remote", "reliable", 1)
func _rpc_message(text: String, col: Color) -> void:
	Game.message(text, col)


func queue_fx(ev: Array) -> void:
	if not guests.is_empty():
		_fx.append(ev)


func send_edit(c: Vector2i, g: int, o: int) -> void:
	if active() and not guests.is_empty():
		for id in guests:
			_rpc_edit.rpc_id(id, c, g, o)


func _from_owner() -> bool:
	return in_raid_view and multiplayer.get_remote_sender_id() == owner_id


@rpc("any_peer", "call_remote", "reliable", 1)
func _rpc_edit(c: Vector2i, g: int, o: int) -> void:
	if _from_owner() and Game.world:
		if Game.world.get_ground(c) != g:
			Game.world.set_ground(c, g)
		if Game.world.get_object(c) != o:
			Game.world.set_object(c, o)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_snapshot(snap: Dictionary) -> void:
	if view and _from_owner():
		view.apply_snapshot(snap)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_creatures(me: int, entries: Array) -> void:
	if view and _from_owner():
		view.raider_id = me
		view.apply_creatures(entries)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_self(st: Dictionary) -> void:
	if _from_owner() and Game.player:
		Game.player.apply_net_state(st)


@rpc("any_peer", "call_remote", "reliable", 2)
func _rpc_full(st: Dictionary) -> void:
	if _from_owner() and Game.player:
		Game.player.apply_net_state(st)


@rpc("any_peer", "call_remote", "unreliable", 3)
func _rpc_fx(evs: Array) -> void:
	if view and _from_owner():
		view.play_fx(evs)


func _process(delta: float) -> void:
	if not active():
		return
	if not guests.is_empty():
		_stream(delta)
	elif in_raid_view and Game.player:
		_mouse_t -= delta
		if _mouse_t <= 0.0:
			_mouse_t = 0.05
			_rpc_mouse.rpc_id(owner_id, Game.player.get_global_mouse_position(), Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))


func _stream(delta: float) -> void:
	## World owner: send each guest what's around them.
	for id in guests.keys():
		if not is_instance_valid(guests[id]):
			guests.erase(id)
	_snap_t -= delta
	if _snap_t <= 0.0:
		_snap_t = 1.0 / SNAP_RATE
		var fx := _fx
		_fx = []
		for id in guests:
			var g: Player = guests[id]
			var snap := NetView.build_snapshot(g)
			var cr: Array = snap.c
			snap.erase("c")
			# small packets: creatures go in chunks so nothing is bigger than one network packet
			for i in range(0, cr.size(), 5):
				_rpc_creatures.rpc_id(id, int(snap.me), cr.slice(i, i + 5))
			for key in ["s", "z", "d", "h"]:
				if (snap[key] as Array).size() > 24:
					snap[key] = (snap[key] as Array).slice(0, 24)
			_rpc_snapshot.rpc_id(id, snap)
			_rpc_self.rpc_id(id, g.export_live())
			var rest := fx
			while not rest.is_empty():
				_rpc_fx.rpc_id(id, rest.slice(0, 12))
				rest = rest.slice(12)
	_full_t -= delta
	if _full_t <= 0.0:
		_full_t = 0.75
		for id in guests:
			_rpc_full.rpc_id(id, guests[id].export_state())


# ================================================================ guest -> world owner
func send_input(method: String, args: Array) -> void:
	if active() and in_raid_view:
		_rpc_input.rpc_id(owner_id, method, args)


func _guest(id: int) -> Player:
	var g = guests.get(id)
	return g if g != null and is_instance_valid(g) else null


@rpc("any_peer", "call_remote", "reliable")
func _rpc_input(method: String, args: Array) -> void:
	if not method in INPUT_METHODS:
		return
	var r := _guest(multiplayer.get_remote_sender_id())
	if r != null:
		r.callv(method, args)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_mouse(aim: Vector2, hold: bool) -> void:
	var r := _guest(multiplayer.get_remote_sender_id())
	if r != null:
		r.net_aim = aim
		r.net_hold = hold
