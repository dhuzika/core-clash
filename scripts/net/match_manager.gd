class_name MatchManager
extends Node
## The 1v1 rules (light version: one raid decides it).
##   PREP     30 min  each player in their own world. The defender has a Core to place.
##   STAGING   5 min  the attacker arrives in the defender's world, in a build zone near the base.
##                    The attacker can't leave the zone, the defender can't leave the base.
##   RAID      6 min  break the core and the attacker wins. Survive and the defender wins.
##                    The core can't be damaged: the raider breaks it by right-clicking it and holding
##                    still, in 2 phases of 15s (like a spike defuse). A finished phase stays done; an
##                    interrupted one (moving, attacking, a skill, stunned, dying) starts over.
##                    The attacker has 3 lives. The defender always respawns, but waits longer each time,
##                    outside the base (so they aren't walled in), or at the core if they press C.
## The defender's computer is the host and runs the rules; the attacker's screen mirrors them.

const BASE_RADIUS := 14      # tiles around the core
const ZONE_RADIUS := 9       # attacker's build zone
const ZONE_DISTANCE := 26    # how far from the core the zone is (siege built at its edge reaches the outer base)
const ATTACKER_LIVES := 3
const CORE_BREAK_PHASE := 15.0   # seconds of holding still per phase
const CORE_BREAK_PHASES := 2
const RESPAWN_OUTSIDE := 4       # the defender respawns this many tiles outside the base ring
# 1v1 build limits per player (attack is otherwise hopeless against a fully towered base)
const BUILD_LIMITS := {Defs.O_ARROW_TOWER: 2, Defs.O_FROST_TOWER: 2, Defs.O_VENOM_TOWER: 2, Defs.O_STORM_SPIRE: 1, Defs.O_MENDING_TOTEM: 1}
# Level cap per battle: nobody can pass this level until that battle ends.
# Only the early-game battle exists for now; mid- and late-game battles will add their caps here.
const BATTLE_LEVEL_CAPS := [30]

var phase := "lobby"         # lobby, prep, staging, raid, over
var battle := 0              # which battle of the match (0 = early game)
var time_left := 0.0
var role := ""               # "defender" / "attacker" (this computer)
var cfg := {"prep": 1800.0, "stage": 300.0, "raid": 360.0, "world": "choice"}   # world: medieval / scifi / choice (each picks)
var is_host := false
var core_cell := Vector2i(-99999, -99999)
var zone_center := Vector2.INF
var base_center := Vector2.INF
var raider: Player = null
var lives := ATTACKER_LIVES
var defender_deaths := 0
var core_hp := 0.0
var core_max := 0.0
var core_phase := 0          # core-break phases done (2 = broken)
var core_break_t := 0.0      # progress in the current phase
var respawn_at_core := false # the defender's choice (C while dead): core instead of outside the base
var _breaker: Player = null
var _break_frame := -100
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
			return "RAID  %s   ·   Core: %s   ·   raider lives %d" % [t, core_state_text(), lives]
		"over":
			return ""
	return ""


func core_state_text() -> String:
	var phase_txt := "" if core_phase == 0 else "half broken, "
	if core_break_t > 0.0:
		return "%sBREAKING %d / %ds (phase %d of %d)" % [phase_txt, ceili(core_break_t), int(CORE_BREAK_PHASE), core_phase + 1, CORE_BREAK_PHASES]
	if core_phase >= CORE_BREAK_PHASES:
		return "broken"
	return "half broken (one more phase)" if core_phase > 0 else "intact"


# ================================================================ breaking the core (host)
func can_break_core(p: Player, c: Vector2i) -> bool:
	var w := Game.world
	return phase == "raid" and c == core_cell and w != null and w.get_object(c) == Defs.O_CORE and w.owner_of(c) != p.team


func core_break_tick(p: Player, delta: float) -> void:
	## The breaker's "break_core" action calls this every physics frame while it stands at the core.
	if not is_host or phase != "raid" or p.has_status("stun") or p.has_status("frozen"):
		return   # no tick this frame: the current phase is interrupted
	if _breaker != p:
		_breaker = p
		core_break_t = 0.0
		Game.message("THE RAIDER IS BREAKING YOUR CORE! (phase %d of %d) Stop them!" % [core_phase + 1, CORE_BREAK_PHASES], Color(1, 0.35, 0.3))
		p.msg("Breaking the core: stay still for %ds (phase %d of %d)." % [int(CORE_BREAK_PHASE), core_phase + 1, CORE_BREAK_PHASES], Color(1, 0.8, 0.4))
	_break_frame = Engine.get_physics_frames()
	core_break_t += delta
	if core_break_t < CORE_BREAK_PHASE:
		return
	core_phase += 1
	core_break_t = 0.0
	if core_phase >= CORE_BREAK_PHASES:
		_breaker = null
		p._action = {}
		Game.world.break_core(core_cell, p)
		return
	Game.message("Your core is HALF BROKEN! One more %ds phase and it falls." % int(CORE_BREAK_PHASE), Color(1, 0.35, 0.3))
	p.msg("Phase 1 done: it stays done. %ds more to break the core." % int(CORE_BREAK_PHASE), Color(1, 0.8, 0.4))


func _check_break() -> void:
	## A breaker that stopped (moved, attacked, used a skill, was stunned, died): the phase starts over.
	if _breaker == null:
		return
	if not is_instance_valid(_breaker) or _breaker.dead or Engine.get_physics_frames() - _break_frame > 3:
		if core_break_t > 0.0:
			Game.message("The core break was interrupted!", Color(0.6, 1, 0.6))
			if is_instance_valid(_breaker):
				_breaker.msg("Interrupted! Phase %d starts over (finished phases stay done)." % (core_phase + 1), Color(1, 0.6, 0.4))
		core_break_t = 0.0
		_breaker = null


# ================================================================ tick
func _process(delta: float) -> void:
	if phase == "lobby" or phase == "over":
		return
	if is_host:
		_check_break()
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
		"core_phase": core_phase, "core_break_t": core_break_t,
		"zone": zone_center, "base": base_center}


func apply_info(info: Dictionary) -> void:
	## Attacker's computer: follow the host's clock and numbers.
	var old := phase
	phase = String(info.phase)
	time_left = float(info.t)
	core_hp = float(info.core_hp)
	core_max = float(info.core_max)
	core_phase = int(info.get("core_phase", 0))
	core_break_t = float(info.get("core_break_t", 0.0))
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
	Game.message("Last chance to build walls: once the raid starts you can only place traps.", Color(1, 0.75, 0.5))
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
	var mercs := 0
	for i in r.inventory.bag_indices():   # mercenary contracts: they come along for the raid
		var it = r.inventory.slots[i]
		if it != null and Items.get_def(it["id"]).has("merc"):
			for n in int(it["count"]):
				r.hire_merc(String(Items.get_def(it["id"]).merc), true)
				mercs += 1
			r.inventory.slots[i] = null
	r.display_name = "Raider"
	r.hp = r.max_hp
	r.respawn_point = zone_center
	raider = r
	var edits := []
	for c in w.edited:
		edits.append([c, w.get_ground(c), w.get_object(c)])
	Game.net.send_world(Game.world_seed, edits, {"zone": zone_center, "base": base_center, "core": core_cell,
		"owners": w.owners, "t": time_left, "kind": w.kind})
	Game.message("The raider has arrived to the %s%s." % [_direction(zone_center - base_center), (" with %d mercenar%s" % [mercs, "y" if mercs == 1 else "ies"]) if mercs > 0 else ""], Color(1, 0.6, 0.4))
	if mercs > 0:
		r.msg("%d mercenar%s came with you." % [mercs, "y" if mercs == 1 else "ies"], Color(1, 0.85, 0.5))


static func _direction(v: Vector2) -> String:
	var a := rad_to_deg(v.angle())
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[int(round(fposmod(a, 360.0) / 45.0)) % 8]


func _start_raid() -> void:
	phase = "raid"
	time_left = float(cfg.raid)
	Game.message("THE RAID BEGINS! Protect your core for %d minutes." % maxi(1, roundi(time_left / 60.0)), Color(1, 0.5, 0.4))
	if role != "attacker":
		Game.message("No more walls, doors or towers now - traps only.", Color(1, 0.7, 0.5))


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
	w.generate(seed_v, Game.WORLD_W, Game.WORLD_H, String(info.get("kind", "medieval")))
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


func scout_report() -> Dictionary:
	## Host: what the attacker's spyglass sees of the defender's base.
	var w := Game.world
	var center: Vector2i = core_cell if core_cell.x > -9999 else Game.player.cell()
	var hide_traps := Game.player.has_milestone("hidden_traps")
	var cells := []
	var counts := {}
	var r := BASE_RADIUS + 4
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var c := center + Vector2i(x, y)
			if not w.built.has(c) or w.built[c][0] != "player":
				continue
			var oid := w.get_object(c)
			var od := Defs.obj(oid)
			if od.has("trap") and hide_traps:
				continue
			cells.append([x, y, oid])
			counts[od.name] = int(counts.get(od.name, 0)) + 1
	return {"cells": cells, "counts": counts, "core": core_cell.x > -9999, "r": r}


var last_scout: Dictionary = {}


func show_scout(rep: Dictionary) -> void:
	last_scout = rep
	var panel := ScoutPanel.new()
	panel.report = rep
	_ui.add_child(panel)
	Game.message("Scout report: %s" % (", ".join(rep.counts.keys().map(func(k): return "%d %s" % [rep.counts[k], k])) if not rep.counts.is_empty() else "nothing built yet"), Color(0.8, 0.9, 1))


func level_cap() -> int:
	## The highest level anyone can reach right now (0 = no cap). Lifted when the battle ends.
	if phase in ["lobby", "over"] or battle >= BATTLE_LEVEL_CAPS.size():
		return 0
	return int(BATTLE_LEVEL_CAPS[battle])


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
	elif phase == "raid" and oid > 0 and Defs.obj(oid).get("block", false):
		return "During the raid you can't build anything that blocks the way (walls, doors, towers...). Traps still work."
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
		p.respawn_point = defender_respawn_point()
		Game.message("You'll respawn %s in %ds (longer every death). Press C to switch between outside the base and your core." % [
			"at your core" if respawn_at_core else "outside your base", int(wait)], Color(1, 0.6, 0.5))
		if raider:
			raider.msg("The defender fell! Back in %ds — go for the core!" % int(wait), Color(0.6, 1, 0.6))


func defender_respawn_point() -> Vector2:
	## Outside the base ring (so the defender isn't walled in by their own buildings), on the side away
	## from the raider's zone; or at the core if they chose it.
	var w := Game.world
	if respawn_at_core or base_center == Vector2.INF or w == null:
		return base_center + Vector2(0, 40)
	var away := 0.0
	if zone_center != Vector2.INF:
		away = (base_center - zone_center).angle()
	var r := float(BASE_RADIUS + RESPAWN_OUTSIDE) * World.TS
	for k in 24:   # try the far side first, then sweep around
		var ang := away + (k + 1) / 2 * (PI / 12.0) * (1.0 if k % 2 == 0 else -1.0)
		var at := base_center + Vector2.from_angle(ang) * r
		if w.is_walkable_static(w.world_to_cell(at)):
			return at
	return base_center + Vector2.from_angle(away) * r


func toggle_respawn_spot() -> void:
	respawn_at_core = not respawn_at_core
	var p := Game.player
	if p.dead:
		p.respawn_point = defender_respawn_point()
	Game.message("You'll respawn %s." % ("at your core" if respawn_at_core else "outside your base"), Color(0.7, 0.9, 1))


func _unhandled_key_input(event: InputEvent) -> void:
	if is_host and phase == "raid" and Game.player.dead and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_C:
		get_viewport().set_input_as_handled()
		toggle_respawn_spot()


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
	battle += 1
	_label.visible = false
	for pl in get_tree().get_nodes_in_group("players"):   # the level cap lifts: banked xp turns into levels
		if pl.has_method("check_level_ups"):
			pl.check_level_ups()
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



# ================================================================ the spyglass report
class ScoutPanel extends PanelContainer:
	var report: Dictionary
	var _life := 25.0

	func _ready() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.07, 0.09, 0.95)
		sb.border_color = Color(0.6, 0.75, 1.0)
		sb.set_border_width_all(2)
		sb.set_content_margin_all(8)
		add_theme_stylebox_override("panel", sb)
		position = Vector2(30, 90)
		custom_minimum_size = Vector2(330, 380)
		mouse_filter = Control.MOUSE_FILTER_STOP
		gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: queue_free())

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(10, 22), "SCOUT REPORT: the defender's base", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.75, 0.88, 1))
		var r := int(report.r)
		var k := 300.0 / (2 * r + 1)
		var o := Vector2(15, 34)
		draw_rect(Rect2(o, Vector2(300, 300)), Color(0.18, 0.3, 0.16))
		draw_arc(o + Vector2(150, 150), MatchManager.BASE_RADIUS * k, 0, TAU, 48, Color(0.4, 0.75, 1, 0.6), 1.5)
		for e in report.cells:
			var od := Defs.obj(int(e[2]))
			var col: Color = od.get("color", Color.WHITE)
			draw_rect(Rect2(o + Vector2((e[0] + r) * k, (e[1] + r) * k), Vector2(k, k)), col)
			if od.get("core", false):
				draw_circle(o + Vector2((e[0] + r + 0.5) * k, (e[1] + r + 0.5) * k), k * 1.2, Color(0.4, 0.9, 1))
		if not report.core:
			draw_string(f, o + Vector2(60, 150), "No core placed yet", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.8, 0.6))
		var y := 352.0
		var line := ", ".join(report.counts.keys().map(func(n): return "%d %s" % [report.counts[n], n]))
		draw_string(f, Vector2(10, y), line if line != "" else "Nothing built yet.", HORIZONTAL_ALIGNMENT_LEFT, 310, 11, Color(1, 1, 1))
		draw_string(f, Vector2(10, y + 18), "(click to close)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7, 0.7, 0.75))
