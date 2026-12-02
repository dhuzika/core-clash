extends Node
## Net (autoload): the LAN connection for a 1v1 and every message between the two computers.
##
## The DEFENDER hosts. The defender's computer runs the defender's world — monsters, defenses,
## both players. During prep each computer plays its own world; only the clock is shared.
## When staging starts, the attacker's character is sent to the host and appears in the
## defender's world; the attacker's screen then shows that world (NetView) and their keys and
## clicks are sent here as commands.
##
## Works over any LAN, including Radmin VPN / Hamachi (they make a virtual LAN). Port 7777 UDP.

signal connected
signal disconnected
signal status_changed(text: String)

const PORT := 7777
const SNAP_RATE := 25.0
const INPUT_METHODS := ["right_click", "left_click", "cast", "use_slot", "select_item", "set_loadout", "learn_skill",
	"upgrade_skill", "add_order_point", "attack_move", "stop_all", "toggle_mount", "jump", "craft_recipe", "cancel_all", "attack_id", "quick_potion", "choose_element", "drink_all_potions", "swap_slots"]

var peer: ENetMultiplayerPeer
var is_host := false
var other_id := 0
var in_raid_view := false     # attacker's computer: showing the defender's world
var view: Node = null          # NetView on the attacker's computer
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


func host(port: int = PORT) -> String:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 1)
	if err != OK:
		peer = null
		return "Couldn't open port %d (error %d). Is another copy of the game running?" % [port, err]
	multiplayer.multiplayer_peer = peer
	is_host = true
	Game.net = self
	return ""


func join(ip: String, port: int = PORT) -> String:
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
	## Round trip to the other computer, in milliseconds (0 if unknown).
	if peer == null or other_id == 0:
		return 0
	var pp := peer.get_peer(other_id if is_host else 1)
	return int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if pp else 0


func leave() -> void:
	if peer:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = null


static func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254"):
			out.append(a)
	out.sort_custom(func(x, y): return x.begins_with("26.") and not y.begins_with("26."))   # Radmin first
	return out


func _on_peer_connected(id: int) -> void:
	other_id = id
	connected.emit()
	status_changed.emit("Your friend connected!" if is_host else "Connected!")


func _on_peer_disconnected(_id: int) -> void:
	disconnected.emit()
	if Game.match_mgr and Game.match_mgr.phase != "over" and Game.match_mgr.phase != "lobby":
		Game.match_mgr.finish("you" , "Your opponent disconnected.")


# ================================================================ match setup
func start_match(cfg: Dictionary) -> void:
	## Host: tell both sides to begin (the host is the defender).
	_rpc_start.rpc(cfg)


@rpc("authority", "call_local", "reliable")
func _rpc_start(cfg: Dictionary) -> void:
	Game.match_mgr.begin(cfg, is_host)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_phase(info: Dictionary) -> void:
	if Game.match_mgr:
		Game.match_mgr.apply_info(info)


func send_phase(info: Dictionary) -> void:
	if active() and other_id != 0:
		_rpc_phase.rpc_id(other_id, info)


@rpc("authority", "call_remote", "reliable")
func _rpc_request_raider() -> void:
	## Host -> attacker: send your character over, staging begins.
	_rpc_submit_raider.rpc_id(1, Game.player.export_state())


func request_raider() -> void:
	_rpc_request_raider.rpc_id(other_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_raider(state: Dictionary) -> void:
	if is_host and Game.match_mgr:
		Game.match_mgr.spawn_raider(state, multiplayer.get_remote_sender_id())


func request_scout() -> void:
	if active() and other_id != 0:
		_rpc_request_scout.rpc_id(other_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_scout() -> void:
	if is_host and Game.match_mgr:
		_rpc_scout_report.rpc_id(multiplayer.get_remote_sender_id(), Game.match_mgr.scout_report())
		Game.message("You feel watched... (the attacker scouted your base)", Color(1, 0.7, 0.5))


@rpc("authority", "call_remote", "reliable", 1)
func _rpc_scout_report(rep: Dictionary) -> void:
	if Game.match_mgr:
		Game.match_mgr.show_scout(rep)


func send_world(seed_v: int, edits: Array, info: Dictionary) -> void:
	_rpc_enter_world.rpc_id(other_id, seed_v, edits, info)


@rpc("authority", "call_remote", "reliable")
func _rpc_enter_world(seed_v: int, edits: Array, info: Dictionary) -> void:
	## Attacker: load the defender's world (same seed = same map) and apply their changes.
	Game.match_mgr.enter_defender_world(seed_v, edits, info)
	in_raid_view = true


@rpc("authority", "call_remote", "reliable")
func _rpc_game_over(winner_role: String, reason: String) -> void:
	if Game.match_mgr:
		Game.match_mgr.show_end(winner_role, reason)


func send_game_over(winner_role: String, reason: String) -> void:
	if active() and other_id != 0:
		_rpc_game_over.rpc_id(other_id, winner_role, reason)


# ================================================================ raid: host -> attacker
func send_message(_peer: int, text: String, col: Color) -> void:
	if active() and other_id != 0:
		_rpc_message.rpc_id(other_id, text, col)


@rpc("authority", "call_remote", "reliable", 1)
func _rpc_message(text: String, col: Color) -> void:
	Game.message(text, col)


func queue_fx(ev: Array) -> void:
	if is_host and Game.match_mgr and Game.match_mgr.raider != null:
		_fx.append(ev)


func send_edit(c: Vector2i, g: int, o: int) -> void:
	if is_host and active() and other_id != 0 and Game.match_mgr and Game.match_mgr.raider != null:
		_rpc_edit.rpc_id(other_id, c, g, o)


@rpc("authority", "call_remote", "reliable", 1)
func _rpc_edit(c: Vector2i, g: int, o: int) -> void:
	if in_raid_view and Game.world:
		if Game.world.get_ground(c) != g:
			Game.world.set_ground(c, g)
		if Game.world.get_object(c) != o:
			Game.world.set_object(c, o)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_snapshot(snap: Dictionary) -> void:
	if view:
		view.apply_snapshot(snap)


@rpc("authority", "call_remote", "unreliable")
func _rpc_creatures(me: int, entries: Array) -> void:
	if view:
		view.raider_id = me
		view.apply_creatures(entries)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_self(st: Dictionary) -> void:
	if in_raid_view and Game.player:
		Game.player.apply_net_state(st)


@rpc("authority", "call_remote", "reliable", 2)
func _rpc_full(st: Dictionary) -> void:
	if in_raid_view and Game.player:
		Game.player.apply_net_state(st)


@rpc("authority", "call_remote", "unreliable", 3)
func _rpc_fx(evs: Array) -> void:
	if view:
		view.play_fx(evs)


func _process(delta: float) -> void:
	if not active():
		return
	var mm = Game.match_mgr
	if is_host and mm != null and mm.raider != null and is_instance_valid(mm.raider) and other_id != 0:
		_snap_t -= delta
		if _snap_t <= 0.0:
			_snap_t = 1.0 / SNAP_RATE
			var snap := NetView.build_snapshot(mm.raider)
			var cr: Array = snap.c
			snap.erase("c")
			# small packets: creatures go in chunks so nothing is bigger than one network packet
			for i in range(0, cr.size(), 5):
				_rpc_creatures.rpc_id(other_id, int(snap.me), cr.slice(i, i + 5))
			for key in ["s", "z", "d", "h"]:
				if (snap[key] as Array).size() > 24:
					snap[key] = (snap[key] as Array).slice(0, 24)
			_rpc_snapshot.rpc_id(other_id, snap)
			_rpc_self.rpc_id(other_id, mm.raider.export_live())
			while not _fx.is_empty():
				_rpc_fx.rpc_id(other_id, _fx.slice(0, 12))
				_fx = _fx.slice(12)
		_full_t -= delta
		if _full_t <= 0.0:
			_full_t = 0.75
			_rpc_full.rpc_id(other_id, mm.raider.export_state())
	elif in_raid_view and Game.player:
		_mouse_t -= delta
		if _mouse_t <= 0.0:
			_mouse_t = 0.05
			_rpc_mouse.rpc_id(1, Game.player.get_global_mouse_position(), Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))


# ================================================================ raid: attacker -> host
func send_input(method: String, args: Array) -> void:
	if active() and in_raid_view:
		_rpc_input.rpc_id(1, method, args)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_input(method: String, args: Array) -> void:
	if not is_host or not method in INPUT_METHODS:
		return
	var r = Game.match_mgr.raider if Game.match_mgr else null
	if r == null or not is_instance_valid(r):
		return
	r.callv(method, args)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_mouse(aim: Vector2, hold: bool) -> void:
	var r = Game.match_mgr.raider if Game.match_mgr else null
	if r != null and is_instance_valid(r):
		r.net_aim = aim
		r.net_hold = hold
