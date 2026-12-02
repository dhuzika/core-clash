class_name RaidMode
extends Node
## Raid vs Bot: you raid a random bot base (RaidBase) like the raider in a 1v1. Both you and the bot
## defender are level 30 with everything maxed (DuelKit). The real raid rules:
##   - 6 minutes, you have 3 lives (you respawn at your camp), the bot respawns at its core
##     (10s, 20s, 30s...)
##   - the core can't be damaged: right-click it and hold still for 2 phases of 15s (a finished phase
##     stays done; moving, attacking, a skill, a stun or dying restarts the current one)
##   - walls, doors and towers are broken with attacks, skills and the Siege Bombs you bring
## Every raid gets a new base and a 20s prep (look at the base, set your skills; Enter starts).
## After each raid: the post-fight report (ArenaReport). F2 changes the builds and the base size.
## You play as team "raider"; the base and the bot are team "player" (the defender's team).

const RAID_TIME := 360.0
const LIVES := 3
const PREP_TIME := 20.0
const CAMP_DIST := 26          # tiles from the core to your camp (like the 1v1 staging zone)
const BOMBS := 4               # Siege Bombs you bring
const BOT_RESPAWN := 10.0      # the bot's wait, x its deaths
const REPORT_DELAY := 1.5

static var current: RaidMode = null

var you: Dictionary = {}
var foe: Dictionary = {}
var bot_slots: Array = ["", "", ""]
var base_size := "random"      # small / medium / large / random
var bot: Player = null
var phase := "prep"            # prep / raid / over
var core_cell := Vector2i(-99999, -99999)
var core_phase := 0
var core_break_t := 0.0
var lives := LIVES
var time_left := RAID_TIME
var bot_deaths := 0
var wins := 0
var losses := 0
var raid_no := 0
var size_used := ""

var _site := Vector2i(-99999, -99999)   # the base's centre (the same spot every raid)
var _camp := Vector2.ZERO
var _guard_r := 0.0
var _prep := 0.0
var _end_t := -1.0
var _waiting := false
var _result := ""
var _breaker: Player = null
var _break_frame := -100
var _you_dead := false
var _bot_dead := false
var _last_build := {}
var _label: Label
var _brain: DuelBot = null


static func core_rules() -> Object:
	## Whoever runs the core-break rules right now: Raid vs Bot, or a real 1v1 raid (MatchManager).
	if current != null and is_instance_valid(current):
		return current
	if Game.match_mgr != null and Game.in_match():
		return Game.match_mgr
	return null


static func owner_player(team: String) -> Player:
	## The player who owns buildings of this team (their level and trap bonuses count).
	if current != null and is_instance_valid(current) and team == "player":
		return current.bot if is_instance_valid(current.bot) else null
	return Game.player


func _ready() -> void:
	current = self
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-460, 8)
	_label.custom_minimum_size = Vector2(920, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_label)


func _exit_tree() -> void:
	if current == self:
		current = null


func begin(you_build: Dictionary, foe_build: Dictionary, slots: Array, size: String) -> void:
	if you_build != you or foe_build != foe:
		wins = 0
		losses = 0
		raid_no = 0
	you = you_build.duplicate()
	foe = foe_build.duplicate()
	bot_slots = slots.duplicate()
	base_size = size
	if _site.x < -9999:
		_setup_world()
	_new_raid()


func _setup_world() -> void:
	Game.swap_world("medieval")
	Game.cheats["no_spawns"] = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var w := Game.world
	_site = w.spawn_cell + Vector2i(0, -12)
	_camp = w.cell_pos(_site + Vector2i(0, CAMP_DIST))


func _clear_field() -> void:
	## Flat empty ground for the base, your camp and the way between them.
	var w := Game.world
	var r := RaidBase.CLEAR_R
	for y in range(-r, CAMP_DIST + 6):
		for x in range(-r, r + 1):
			var c := _site + Vector2i(x, y)
			w.set_ground(c, Defs.G_GRASS)
			w.set_object(c, 0)
			w.struct_hp.erase(c)
			w.owners.erase(c)
			w.defenses.erase(c)
			w.built.erase(c)


func bot_loadout(rng: RandomNumberGenerator) -> Array:
	var pool := DuelKit.skill_pool(foe)
	var chosen := []
	for s in bot_slots:
		chosen.append(String(s) if String(s) in pool and not String(s) in chosen else "")
	var left := pool.filter(func(id): return not id in chosen)
	for i in 3:
		if chosen[i] == "" and not left.is_empty():
			chosen[i] = left.pop_at(rng.randi() % left.size())
	return chosen


func _new_raid() -> void:
	_waiting = false
	_end_t = -1.0
	raid_no += 1
	phase = "prep"
	core_phase = 0
	core_break_t = 0.0
	_breaker = null
	lives = LIVES
	time_left = RAID_TIME
	bot_deaths = 0
	_you_dead = false
	_bot_dead = false
	for g in ["allies", "undead_minions", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	if is_instance_valid(bot):
		bot.queue_free()
	bot = null
	Game.time = Game.DAY_LENGTH * 0.5
	_clear_field()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	size_used = base_size if base_size in RaidBase.SIZES else RaidBase.SIZES[rng.randi() % RaidBase.SIZES.size()]
	var info := RaidBase.build(Game.world, _site, size_used, rng)
	core_cell = info.core
	_guard_r = (float(info.radius) + 2.5) * World.TS
	# you: the raider
	var p := Game.player
	p.team = "raider"
	if p.dead:
		p.dead = false
		p.visible = true
		p.collision_layer = 2
	p.companions.clear()
	p._comp_respawn.clear()
	p.teleport(_camp, true)
	DuelKit.apply(p, you, p.loadout if _last_build == you else [])
	_last_build = you.duplicate()
	p.inventory.add("siege_bomb", BOMBS)
	p.respawn_point = _camp
	# the bot: the defender, inside its walls
	var spots: Array = info.inside
	var at := Game.world.cell_pos(spots[rng.randi() % spots.size()] if not spots.is_empty() else core_cell + Vector2i(1, 1))
	bot = Player.new()
	bot.team = "player"
	bot.remote = true
	bot.global_position = at
	Game.world.ysort.add_child(bot)
	DuelKit.apply(bot, foe, bot_loadout(rng), rng)
	bot.display_name = "Bot"
	bot.own_doors = info.doors
	bot.respawn_point = at
	var brain := DuelBot.new()
	brain.foe = p
	brain.guard_point = Game.world.cell_pos(core_cell)
	brain.guard_radius = _guard_r
	brain.delay = 1e9   # waits out the prep
	bot.add_child(brain)
	_brain = brain
	CombatLog.begin()
	_prep = PREP_TIME
	Game.message("Raid %d: a %s base defended by the bot (%s)." % [raid_no, size_used, DuelKit.describe(foe)], Color(1, 0.9, 0.5))
	Game.message("PREP: look at the base, set your skills with Tab. The raid starts in %ds (Enter: now). You have %d Siege Bombs." % [int(PREP_TIME), BOMBS],
		Color(0.6, 1, 0.8))


func start_now() -> void:
	if phase != "prep":
		return
	_prep = 0.0
	phase = "raid"
	var p := Game.player
	p.teleport(_camp, true)
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	p._ult_cd = 0.0
	p.hp = p.max_hp
	if is_instance_valid(_brain):
		_brain.delay = 0.0
	CombatLog.begin()
	Game.message("THE RAID BEGINS! Break the core within %d minutes. You have %d lives." % [int(RAID_TIME / 60.0), lives], Color(1, 0.5, 0.4))


# ================================================================ the core (same rules as a 1v1)
func can_break_core(p: Player, c: Vector2i) -> bool:
	var w := Game.world
	return phase == "raid" and c == core_cell and w.get_object(c) == Defs.O_CORE and w.owner_of(c) != p.team


func core_break_tick(p: Player, delta: float) -> void:
	if phase != "raid" or p.has_status("stun") or p.has_status("frozen"):
		return
	if _breaker != p:
		_breaker = p
		core_break_t = 0.0
		p.msg("Breaking the core: stay still for %ds (phase %d of %d)." % [int(MatchManager.CORE_BREAK_PHASE), core_phase + 1, MatchManager.CORE_BREAK_PHASES],
			Color(1, 0.8, 0.4))
	_break_frame = Engine.get_physics_frames()
	core_break_t += delta
	if core_break_t < MatchManager.CORE_BREAK_PHASE:
		return
	core_phase += 1
	core_break_t = 0.0
	if core_phase >= MatchManager.CORE_BREAK_PHASES:
		_breaker = null
		p._action = {}
		Game.world.break_core(core_cell, p)
		var used := RAID_TIME - time_left
		_finish(true, "You broke the core in %d:%02d!" % [int(used) / 60, int(used) % 60])
		return
	p.msg("Phase 1 done: it stays done. %ds more to break the core." % int(MatchManager.CORE_BREAK_PHASE), Color(1, 0.8, 0.4))


func core_state_text() -> String:
	var half := "" if core_phase == 0 else "half broken, "
	if core_break_t > 0.0:
		return "%sBREAKING %d / %ds (phase %d of %d)" % [half, ceili(core_break_t), int(MatchManager.CORE_BREAK_PHASE), core_phase + 1, MatchManager.CORE_BREAK_PHASES]
	if core_phase >= MatchManager.CORE_BREAK_PHASES:
		return "broken"
	return "half broken (one more phase)" if core_phase > 0 else "intact"


func _check_break() -> void:
	if _breaker == null:
		return
	if not is_instance_valid(_breaker) or _breaker.dead or Engine.get_physics_frames() - _break_frame > 3:
		if core_break_t > 0.0 and is_instance_valid(_breaker):
			_breaker.msg("Interrupted! Phase %d starts over (finished phases stay done)." % (core_phase + 1), Color(1, 0.6, 0.4))
		core_break_t = 0.0
		_breaker = null


# ================================================================ tick
func _process(delta: float) -> void:
	if you.is_empty():
		return
	Game.time = Game.DAY_LENGTH * 0.5
	if _waiting:   # the report (or the setup opened from it) was closed: a new base
		_new_raid()
		return
	if phase == "over":
		if _end_t > 0.0:
			_end_t -= delta
			if _end_t <= 0.0:
				show_report()
		_update_label()
		return
	if _prep > 0.0:
		_prep -= delta
		if _prep <= 0.0:
			start_now()
		_update_label()
		return
	var p := Game.player
	_check_break()
	time_left -= delta
	if p.dead and not _you_dead:
		_you_dead = true
		lives -= 1
		if lives <= 0:
			_finish(false, "You died %d times." % LIVES)
			return
		p._respawn_t = 6.0
		p.respawn_point = _camp
		Game.message("You fell! %d %s left: back at your camp in 6s." % [lives, "life" if lives == 1 else "lives"], Color(1, 0.5, 0.45))
	elif not p.dead:
		_you_dead = false
	if is_instance_valid(bot):
		if bot.dead and not _bot_dead:
			_bot_dead = true
			bot_deaths += 1
			bot._respawn_t = BOT_RESPAWN * bot_deaths
			Game.message("The bot fell! It's back at its core in %ds. Go for the core!" % int(bot._respawn_t), Color(0.5, 1, 0.5))
		elif not bot.dead:
			_bot_dead = false
	if time_left <= 0.0:
		_finish(false, "Time's up: the core held.")
		return
	_update_label()


func _finish(won: bool, reason: String) -> void:
	phase = "over"
	CombatLog.active = false
	_breaker = null
	if won:
		wins += 1
	else:
		losses += 1
	_result = reason
	_end_t = REPORT_DELAY
	Game.message(("RAID WON! " if won else "RAID FAILED. ") + reason, Color(0.5, 1, 0.5) if won else Color(1, 0.5, 0.45))


func show_report() -> void:
	_end_t = -1.0
	_waiting = true
	var r := ArenaReport.new()
	r.you = Game.player
	r.bot = bot
	r.fight_time = RAID_TIME - time_left
	r.next_text = "Next raid (new base)  (Enter)"
	r.title = "Raid %d: %s   (won %d – lost %d)" % [raid_no, _result, wins, losses]
	get_tree().current_scene.add_child(r)


func _update_label() -> void:
	var t := "%d:%02d" % [int(maxf(0.0, time_left)) / 60, int(maxf(0.0, time_left)) % 60]
	var top := "RAID vs BOT   %s   ·   Core: %s   ·   lives %d   ·   raids won %d – lost %d" % [t, core_state_text(), lives, wins, losses]
	if _prep > 0.0:
		top = "RAID vs BOT   ·   PREP %ds: look at the base, Tab to choose your skills, Enter to start now" % ceili(_prep)
	elif phase == "over":
		top = "RAID vs BOT   ·   " + _result
	var bot_txt := ""
	if is_instance_valid(bot):
		bot_txt = "  (%d / %d hp)" % [int(bot.hp), int(bot.max_hp)] if not bot.dead else "  (down: back in %ds)" % ceili(bot._respawn_t)
	_label.text = "%s\nYou: %s   vs   Bot: %s%s   ·   %s base\nBreak walls and doors (right click, skills, Siege Bombs), then right click the core and hold still 2 × 15s.   F2: change builds" % [
		top, DuelKit.describe(you), DuelKit.describe(foe), bot_txt, size_used]


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _prep > 0.0 and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		start_now()
	elif event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		get_tree().current_scene.add_child(ArenaSetup.new())
