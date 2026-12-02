class_name ArenaMode
extends Node
## Arena vs Bot: you 1v1 a bot. Both are level 30 with everything maxed (DuelKit), on a flat
## empty clearing at the map's spawn: no monsters, always midday, PvP damage rules.
## When someone falls, the post-fight report (ArenaReport: damage and crowd control per skill,
## both ways) opens; Enter starts the next round. F2 opens the setup to change the builds.
## After Fight! (and after changing builds) there's a PREP_TIME prep with no bot yet: choose your
## skills with Tab, Enter starts the fight early. Then everyone is reset and the bot comes in.
## The bot is DuelBot, the same one the PvP balance lab uses.

const START_GAP := 210.0     # px between you and the bot at the start of a round (both on screen)
const ARENA_R := 40          # tiles of cleared ground around the centre
const ROUND_DELAY := 1.5     # seconds after a kill before the report opens
const COUNTDOWN := 2.0       # the bot waits this long at the start of a round
const PREP_TIME := 20.0      # seconds to pick your skills before the first round of a matchup

static var current: ArenaMode = null

var you: Dictionary = {}     # your build (DuelKit)
var foe: Dictionary = {}     # the bot's build
var bot_slots: Array = ["", "", ""]   # the bot's Q/W/E: a skill id, or "" = random each round
var score := [0, 0]          # you, bot
var draws := 0
var round_no := 0
var bot: Player = null

var _center := Vector2.ZERO
var _next_t := -1.0          # > 0: seconds until the next round
var _countdown := 0.0
var _prep := 0.0             # > 0: prep time left (no bot yet)
var _prep_next := false      # the next round starts with a prep
var _bot_lo: Array = []      # the bot's Q/W/E for this round (picked when the round is set up)
var _fight_t := 0.0          # how long this round's fight has lasted
var _waiting := false        # the round is over and the report is up: the next round starts once it's closed
var _result := ""
var _last_build := {}        # your build last round: your Q/W/E are kept while it stays the same
var _label: Label


func _ready() -> void:
	current = self
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-420, 8)
	_label.custom_minimum_size = Vector2(840, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_label)


func _exit_tree() -> void:
	if current == self:
		current = null


func begin(you_build: Dictionary, foe_build: Dictionary, slots: Array) -> void:
	## (Re)start the arena with these builds. The score resets when a build changes.
	if you_build != you or foe_build != foe:
		score = [0, 0]
		draws = 0
		round_no = 0
	you = you_build.duplicate()
	foe = foe_build.duplicate()
	bot_slots = slots.duplicate()
	if _center == Vector2.ZERO:
		_setup_world()
	_prep_next = true
	_new_round()


func _setup_world() -> void:
	Game.swap_world("medieval")
	Game.cheats["no_spawns"] = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	_center = Game.world.cell_pos(Game.world.spawn_cell)


func _clear_arena() -> void:
	var w := Game.world
	var cc := w.world_to_cell(_center)
	for y in range(cc.y - ARENA_R, cc.y + ARENA_R + 1):
		for x in range(cc.x - ARENA_R, cc.x + ARENA_R + 1):
			w.set_ground(Vector2i(x, y), Defs.G_GRASS)
			w.set_object(Vector2i(x, y), 0)


func bot_loadout(rng: RandomNumberGenerator) -> Array:
	## The bot's Q/W/E: the skills you picked, the "random" slots filled from what's left.
	var pool := DuelKit.skill_pool(foe)
	var chosen := []
	for s in bot_slots:
		chosen.append(String(s) if String(s) in pool and not String(s) in chosen else "")
	var left := pool.filter(func(id): return not id in chosen)
	for i in 3:
		if chosen[i] == "" and not left.is_empty():
			chosen[i] = left.pop_at(rng.randi() % left.size())
	return chosen


func _new_round() -> void:
	_next_t = -1.0
	_waiting = false
	round_no += 1
	if is_instance_valid(bot):
		bot.queue_free()
	bot = null
	_ready_you()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_bot_lo = bot_loadout(rng)
	Game.message("Round %d: you (%s) vs the bot (%s)." % [round_no, DuelKit.describe(you), DuelKit.describe(foe)], Color(1, 0.9, 0.5))
	var ult := String(Orders.ultimate({String(foe.order): DuelKit.ORDER_POINTS}).get("name", "-"))
	if foe.order == "elemental":
		var el := String(foe.get("element", ""))
		ult = String(Orders.element_ult(el, 1).name) if el in Orders.ELEMENTS else "a random element's first ultimate"
	Game.message("Bot skills: %s.  Ultimate: %s." % [", ".join(_bot_lo.filter(func(id): return id != "").map(
		func(id): return Skills.DEFS[id].name)), ult], Color(1, 0.75, 0.6))
	if _prep_next:
		_prep_next = false
		_prep = PREP_TIME
		Game.message("PREP: press Tab to choose your Q / W / E skills. The fight starts in %ds (Enter: start now)." % int(PREP_TIME), Color(0.6, 1, 0.8))
	else:
		_spawn_bot()


func _ready_you() -> void:
	## Clear the field and put you at your start: full health, cooldowns ready, your Q/W/E kept.
	for g in ["allies", "undead_minions", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	_clear_arena()
	Game.time = Game.DAY_LENGTH * 0.5
	var p := Game.player
	if p.dead:
		p.dead = false
		p.visible = true
		p.collision_layer = 2
	p.companions.clear()   # the old ones are being deleted: summon fresh ones
	p._comp_respawn.clear()
	p.teleport(_center + Vector2(-START_GAP / 2.0, 0), true)
	DuelKit.apply(p, you, p.loadout if _last_build == you else [])
	_last_build = you.duplicate()


func start_now() -> void:
	## End the prep: everyone back to the start, fresh, and the bot comes in.
	if _prep <= 0.0:
		return
	_prep = 0.0
	_ready_you()
	_spawn_bot()


func _spawn_bot() -> void:
	var p := Game.player
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	bot = Player.new()
	bot.team = "raider"
	bot.remote = true
	bot.global_position = _center + Vector2(START_GAP / 2.0, 0)
	Game.world.ysort.add_child(bot)
	DuelKit.apply(bot, foe, _bot_lo, rng)
	bot.display_name = "Bot"
	bot.face_toward(p.global_position)
	var brain := DuelBot.new()
	brain.foe = p
	brain.delay = COUNTDOWN
	bot.add_child(brain)
	_countdown = COUNTDOWN
	_fight_t = 0.0
	CombatLog.begin()
	p._dot_src = ""   # nothing from last round carries over
	p._dot_by = null


func _process(delta: float) -> void:
	if you.is_empty():
		return
	Game.time = Game.DAY_LENGTH * 0.5
	var p := Game.player
	if p.dead:
		p._respawn_t = 999.0   # the arena brings you back for the next round, not the normal respawn
	_countdown -= delta
	if _waiting:   # the report (or the setup opened from it) was closed: next round
		_new_round()
		return
	if is_instance_valid(bot) and not bot.dead and not p.dead and _next_t <= 0.0:
		_fight_t += delta
	if _prep > 0.0:
		_prep -= delta
		if _prep <= 0.0:
			_prep = 0.01
			start_now()
	elif _next_t > 0.0:
		_next_t -= delta
		if _next_t <= 0.0:
			show_report()
	elif is_instance_valid(bot) and (p.dead or bot.dead):
		CombatLog.active = false
		if p.dead and bot.dead:
			draws += 1
			_result = "Both fell: a draw"
			Game.message("Both fell: a draw.", Color(0.9, 0.9, 0.9))
		elif bot.dead:
			score[0] += 1
			_result = "You win the round!"
			Game.message("You win the round!", Color(0.5, 1, 0.5))
		else:
			score[1] += 1
			_result = "The bot wins the round"
			Game.message("The bot wins the round.", Color(1, 0.5, 0.45))
		_next_t = ROUND_DELAY
	_update_label()


func show_report() -> void:
	## The post-fight report; closing it (Enter / Next round / the setup's Resume) starts the next round.
	_next_t = -1.0
	_waiting = true
	var r := ArenaReport.new()
	r.you = Game.player
	r.bot = bot
	r.fight_time = _fight_t
	r.title = "Round %d: %s   (You %d – %d Bot)" % [round_no, _result, score[0], score[1]]
	get_tree().current_scene.add_child(r)


func _update_label() -> void:
	var top := "ARENA   You %d  –  %d Bot%s   ·   Round %d" % [score[0], score[1], "   (%d draws)" % draws if draws > 0 else "", round_no]
	if _prep > 0.0:
		top += "   ·   PREP %ds: Tab to choose your skills, Enter to start now" % ceili(_prep)
	elif _countdown > 0.0 and _next_t <= 0.0:
		top += "   ·   the bot starts in %d..." % ceili(_countdown)
	elif _next_t > 0.0:
		top += "   ·   " + _result
	var bot_hp := ""
	if is_instance_valid(bot) and not bot.dead:
		bot_hp = "  (%d / %d hp)" % [int(bot.hp), int(bot.max_hp)]
	_label.text = "%s\nYou: %s   vs   Bot: %s%s\nF2: change builds   ·   Tab: your skills (Q/W/E)" % [top, DuelKit.describe(you), DuelKit.describe(foe), bot_hp]


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _prep > 0.0 \
			and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		start_now()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		get_tree().current_scene.add_child(ArenaSetup.new())
