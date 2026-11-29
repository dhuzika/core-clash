class_name MatchManager
extends Node
## The 1v1 rules (light version: one raid decides it).
##   PREP     30 min  each player in their own world. The defender has a Core to place.
##   STAGING   5 min  the attacker arrives in the defender's world, in a build zone near the base.
##                    The attacker can't leave the zone, the defender can't leave the base.
##   RAID     15 min  break the core and the attacker wins. Survive and the defender wins.
##                    The attacker has 3 lives. The defender always respawns, but waits longer each time.
## The defender's computer is the host and runs the rules; the attacker's screen mirrors them.

const BASE_RADIUS := 14      # tiles around the core
const ZONE_RADIUS := 9       # attacker's build zone
const ZONE_DISTANCE := 26    # how far from the core the zone is (siege built at its edge reaches the outer base)
const ATTACKER_LIVES := 3
# 1v1 build limits per player (attack is otherwise hopeless against a walled, towered base)
const BUILD_LIMITS := {Defs.O_STONE_WALL: 6, Defs.O_ARROW_TOWER: 1}

var phase := "lobby"         # lobby, prep, staging, raid, over
var time_left := 0.0
var role := ""               # "defender" / "attacker" (this computer)
var cfg := {"prep": 1800.0, "stage": 300.0, "raid": 900.0}
var is_host := false
var core_cell := Vector2i(-99999, -99999)
var zone_center := Vector2.INF
var base_center := Vector2.INF
var raider: Player = null
var lives := ATTACKER_LIVES
var defender_deaths := 0
var core_hp := 0.0
var core_max := 0.0
var _info_t := 0.0
var _ui: CanvasLayer
var _label: Label
var _rings: MatchRings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.match_mgr = self
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-330, 44)
	_label.custom_minimum_size = Vector2(500, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.visible = false
	_ui.add_child(_label)


# ================================================================ start
func begin(c: Dictionary, host: bool) -> void:
	cfg.merge(c, true)
	is_host = host
	role = "defender" if host else "attacker"
	phase = "prep"
	time_left = float(cfg.prep)
	_label.visible = true
	get_tree().paused = false
	for m in get_tree().get_nodes_in_group("main_menu"):
		m.close_for_match()
	var p := Game.player
	if role == "defender":
		p.inventory.add("core", 1)
		Game.message("1v1 started! You DEFEND. Place your Core (in your backpack) and build defenses: the raider arrives in %d min." % ceili(time_left / 60.0), Color(0.6, 0.9, 1))
	else:
		Game.message("1v1 started! You ATTACK. Gear up in your own world: in %d min you'll be sent next to the defender's base." % ceili(time_left / 60.0), Color(1, 0.75, 0.5))


func phase_text() -> String:
	var t := "%d:%02d" % [int(time_left) / 60, int(time_left) % 60]
	if Game.net and Game.net.active() and phase in ["staging", "raid"]:
		t += "   ·   ping %d ms" % Game.net.ping_ms()
	match phase:
		"prep":
			return "PREP  %s   ·   you %s%s" % [t, role.to_upper(), "   ·   place your Core!" if role == "defender" and core_cell.x < -9999 else ""]
		"staging":
			return "STAGING  %s   ·   %s" % [t, "build your siege inside the orange zone" if role == "attacker" else "the raider is setting up nearby — stay in your base"]
		"raid":
			return "RAID  %s   ·   Core %d / %d   ·   raider lives %d" % [t, int(core_hp), int(core_max), lives]
		"over":
			return ""
	return ""


# ================================================================ tick
func _process(delta: float) -> void:
	if phase == "lobby" or phase == "over":
		return
	if is_host:
		time_left -= delta
		if core_cell.x > -9999 and Game.world:
			core_max = Game.world.structure_max(core_cell) if Game.world.get_object(core_cell) == Defs.O_CORE else core_max
			core_hp = Game.world.structure_hp(core_cell) if Game.world.get_object(core_cell) == Defs.O_CORE else 0.0
		if time_left <= 0.0:
			match phase:
				"prep": _start_staging()
				"staging": _start_raid()
				"raid":
					var mins := maxi(1, roundi(float(cfg.raid) / 60.0))
					finish("defender", "The core held for %d minute%s!" % [mins, "" if mins == 1 else "s"])
		_info_t -= delta
		if _info_t <= 0.0 and Game.net:
			_info_t = 0.5
			Game.net.send_phase(get_info())
	else:
		time_left = maxf(0.0, time_left - delta)
	_label.text = phase_text()


func _physics_process(_delta: float) -> void:
	if not is_host or phase != "staging":
		return
	# staging: the attacker stays in the zone, the defender stays in the base
	_confine(Game.player, base_center, BASE_RADIUS * World.TS)
	if raider != null and is_instance_valid(raider):
		_confine(raider, zone_center, ZONE_RADIUS * World.TS)


func _confine(p: Player, center: Vector2, r: float) -> void:
	if p == null or center == Vector2.INF:
		return
	var d := p.global_position - center
	if d.length() > r:
		p.global_position = center + d.normalized() * (r - 2.0)
		p.stop()


func get_info() -> Dictionary:
	return {"phase": phase, "t": time_left, "core_hp": core_hp, "core_max": core_max, "lives": lives,
		"zone": zone_center, "base": base_center}


func apply_info(info: Dictionary) -> void:
	## Attacker's computer: follow the host's clock and numbers.
	var old := phase
	phase = String(info.phase)
	time_left = float(info.t)
	core_hp = float(info.core_hp)
	core_max = float(info.core_max)
	lives = int(info.lives)
	zone_center = info.zone
	base_center = info.base
	if old != phase and phase == "raid":
		Game.message("THE RAID BEGINS! Break the core within %d minutes. You have %d lives." % [maxi(1, roundi(time_left / 60.0)), lives], Color(1, 0.5, 0.4))


# ================================================================ phases (host)
func _start_staging() -> void:
	var w := Game.world
	var p := Game.player
	if core_cell.x < -9999:   # never placed: put it down where the defender stands
		p.inventory.remove("core", p.inventory.count_of("core"))
		var c := p.cell()
		for r in range(1, 6):
			var found := false
			for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
				if w.can_place(c + d, Items.get_def("core")):
					w.place(c + d, Items.get_def("core"))
					found = true
					break
			if found:
				break
		Game.message("You didn't place your core — it was placed for you.", Color(1, 0.7, 0.5))
	else:
		p.inventory.remove("core", p.inventory.count_of("core"))
	base_center = w.cell_pos(core_cell)
	zone_center = _pick_zone()
	phase = "staging"
	time_left = float(cfg.stage)
	_attach_rings()
	if p.global_position.distance_to(base_center) > BASE_RADIUS * World.TS:
		p.teleport(base_center + Vector2(0, 40), true)
	Game.message("STAGING: the raider is arriving! You can't leave your base for %d min." % ceili(time_left / 60.0), Color(1, 0.75, 0.5))
	if Game.net:
		Game.net.request_raider()


func _pick_zone() -> Vector2:
	var w := Game.world
	var best := Vector2.INF
	var best_score := -1.0
	for attempt in 60:
		var ang := randf() * TAU
		var c := core_cell + Vector2i(Vector2.from_angle(ang) * randf_range(ZONE_DISTANCE - 4, ZONE_DISTANCE + 4))
		if not w.in_bounds(c) or c.x >= w.width:
			continue
		var open := 0
		for y in range(-4, 5, 2):
			for x in range(-4, 5, 2):
				if w.is_walkable_static(c + Vector2i(x, y)):
					open += 1
		if w.is_walkable_static(c) and open > best_score:
			best_score = open
			best = w.cell_pos(c)
			if open >= 23:
				break
	return best if best != Vector2.INF else w.cell_pos(core_cell + Vector2i(ZONE_DISTANCE, 0))


func spawn_raider(state: Dictionary, peer: int) -> void:
	var w := Game.world
	var r := Player.new()
	r.remote = true
	r.peer_id = peer
	r.team = "raider"
	r.name = "Raider"
	r.global_position = zone_center
	w.ysort.add_child(r)
	r.import_state(state)
	r.display_name = "Raider"
	r.hp = r.max_hp
	r.respawn_point = zone_center
	raider = r
	var edits := []
	for c in w.edited:
		edits.append([c, w.get_ground(c), w.get_object(c)])
	Game.net.send_world(Game.world_seed, edits, {"zone": zone_center, "base": base_center, "core": core_cell,
		"owners": w.owners, "t": time_left})
	Game.message("The raider has arrived to the %s." % _direction(zone_center - base_center), Color(1, 0.6, 0.4))


static func _direction(v: Vector2) -> String:
	var a := rad_to_deg(v.angle())
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[int(round(fposmod(a, 360.0) / 45.0)) % 8]


func _start_raid() -> void:
	phase = "raid"
	time_left = float(cfg.raid)
	Game.message("THE RAID BEGINS! Protect your core for %d minutes." % maxi(1, roundi(time_left / 60.0)), Color(1, 0.5, 0.4))


# ================================================================ attacker: load the defender's world
func enter_defender_world(seed_v: int, edits: Array, info: Dictionary) -> void:
	var old: World = Game.world
	var main := old.get_parent()
	var p := Game.player
	for c in get_tree().get_nodes_in_group("allies"):
		c.queue_free()
	old.ysort.remove_child(p)
	var w := World.new()
	w.name = "DefenderWorld"
	main.add_child(w)
	main.move_child(w, old.get_index())
	Game.world = w
	old.name = "OldWorld"
	old.queue_free()
	w.generate(seed_v, Game.WORLD_W, Game.WORLD_H)
	for e in edits:
		w.set_ground(e[0], e[1])
		w.set_object(e[0], e[2])
	w.owners = info.owners
	w.ysort.add_child(p)
	p.net_proxy = true
	p.set_physics_process(false)
	p.set_process(false)
	p.collision_layer = 0
	p.collision_mask = 0
	if p.kit:
		p.kit.set_process(false)
	p.global_position = info.zone
	p.team = "raider"
	zone_center = info.zone
	base_center = info.base
	core_cell = info.core
	phase = "staging"
	time_left = float(info.t)
	var v := NetView.new()
	v.z_index = 20
	w.add_child(v)
	Game.net.view = v
	if Game.hud:
		Game.hud.rebind_world()
	_attach_rings()
	var cam := p.get_viewport().get_camera_2d()
	if cam:
		cam.reset_smoothing()
	Game.message("You arrive near the defender's base (the blue ring). Build your siege inside the orange zone: the raid starts in %d min." % ceili(time_left / 60.0), Color(1, 0.75, 0.5))


func _attach_rings() -> void:
	if _rings != null and is_instance_valid(_rings):
		_rings.queue_free()
	_rings = MatchRings.new()
	_rings.mm = self
	_rings.z_index = -3
	Game.world.add_child(_rings)


# ================================================================ rules
func on_core_placed(c: Vector2i) -> void:
	core_cell = c
	core_max = Game.world.structure_max(c)
	core_hp = core_max
	base_center = Game.world.cell_pos(c)
	if phase == "prep":
		Game.message("Core placed. Your base is the area around it (blue ring once the raider comes).", Color(0.6, 0.9, 1))
		_attach_rings()


func can_move_core() -> bool:
	return phase == "prep" or phase == "lobby"


func can_build_at(p: Player, c: Vector2i, item: Dictionary) -> bool:
	return build_block_reason(p, c, item) == ""


func build_block_reason(p: Player, c: Vector2i, item: Dictionary) -> String:
	var pos := Game.world.cell_pos(c)
	if item.get("place", "") == "core" and core_cell.x > -9999 and Game.world.get_object(core_cell) == Defs.O_CORE:
		return "You already placed your core."
	var oid := Defs.object_id(String(item.get("place", "")))
	if phase != "lobby" and BUILD_LIMITS.has(oid) and Game.world.built_count(p.team, oid) >= int(BUILD_LIMITS[oid]):
		return "1v1 limit: you can only have %d %s%s." % [BUILD_LIMITS[oid], Defs.obj(oid).name, "s" if int(BUILD_LIMITS[oid]) > 1 else ""]
	if p.team == "raider":
		if zone_center == Vector2.INF or pos.distance_to(zone_center) > ZONE_RADIUS * World.TS:
			return "You can only build inside your zone (the orange ring)."
	elif phase == "staging" and pos.distance_to(base_center) > BASE_RADIUS * World.TS:
		return "During staging you can only build inside your base."
	return ""


func on_player_died(p: Player) -> void:
	if not is_host or phase == "over":
		return
	if p == raider:
		lives -= 1
		Game.message("The raider fell! (%d lives left)" % lives, Color(0.6, 1, 0.6))
		p.msg("You died! %d lives left." % lives, Color(1, 0.4, 0.3))
		if lives <= 0 and phase == "raid":
			finish("defender", "The raider died 3 times.")
			return
		p._respawn_t = 6.0
		p.respawn_point = zone_center
	elif p == Game.player:
		defender_deaths += 1
		var wait := 10.0 * defender_deaths
		p._respawn_t = wait
		p.respawn_point = base_center + Vector2(0, 40)
		Game.message("You'll respawn at your core in %ds (longer every death)." % int(wait), Color(1, 0.6, 0.5))
		if raider:
			raider.msg("The defender fell! Back in %ds — go for the core!" % int(wait), Color(0.6, 1, 0.6))


func on_core_destroyed(_by: Creature) -> void:
	if is_host and phase != "over":
		finish("attacker", "The core was destroyed!")


func finish(winner_role: String, reason: String) -> void:
	## Host decides; "you" means: the player on this computer wins (opponent left).
	if phase == "over":
		return
	var w := winner_role
	if w == "you":
		w = role
	phase = "over"
	if Game.net and is_host:
		Game.net.send_game_over(w, reason)
	show_end(w, reason)


func show_end(winner_role: String, reason: String) -> void:
	phase = "over"
	_label.visible = false
	var won := winner_role == role
	var layer := CanvasLayer.new()
	layer.layer = 80
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-300, -120)
	vb.custom_minimum_size = Vector2(600, 240)
	vb.add_theme_constant_override("separation", 16)
	layer.add_child(vb)
	var title := Label.new()
	title.text = "YOU WON!" if won else "YOU LOST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.3) if won else Color(1, 0.35, 0.3))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	vb.add_child(title)
	var why := Label.new()
	why.text = reason
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	why.add_theme_font_size_override("font_size", 22)
	vb.add_child(why)
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(0, 44)
	quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit)
	get_tree().paused = true
	print("GAME OVER: %s (%s)" % ["YOU WON" if won else "YOU LOST", reason])


# ================================================================ the rings on the map
class MatchRings extends Node2D:
	var mm: MatchManager

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if mm.base_center != Vector2.INF and mm.phase in ["prep", "staging", "raid"]:
			var col := Color(0.4, 0.75, 1.0, 0.55 if mm.phase == "staging" else 0.25)
			draw_arc(mm.base_center, MatchManager.BASE_RADIUS * World.TS, 0, TAU, 96, col, 3.0)
		if mm.zone_center != Vector2.INF and mm.phase in ["staging", "raid"]:
			var zc := Color(1.0, 0.6, 0.25, 0.6 if mm.phase == "staging" else 0.3)
			draw_arc(mm.zone_center, MatchManager.ZONE_RADIUS * World.TS, 0, TAU, 72, zc, 3.0)
