extends Node
## PvP balance lab: bot-vs-bot duels between random MEDIEVAL builds, as fast as the engine runs.
##   godot --headless --path . --fixed-fps 60 -- --duelsim --duels=200 --seed=1 --out=/tmp/duels_1.jsonl
##   optional: --a_order=<sub-class> (side A is always that sub-class), --nomount=1 (Outriders on foot)
## Every finished duel is written as one JSON line. tools/duel_sim.sh runs many of these in
## parallel and tools/duel_report.py turns the lines into win-rate tables.
##
## The builds and how they're set up: DuelKit. How the bots play: DuelBot (the same bot as
## Arena vs Bot). Each fight: a flat empty field, the two start START_GAP apart, random Q/W/E.

const START_GAP := 320.0      # px between the fighters at the start (outside every basic attack range)
const MAX_TIME := 120.0       # no kill after 2 minutes = draw
const ARENA_R := 40           # tiles of flat empty grass around the arena centre

var _rng := RandomNumberGenerator.new()
var _out: FileAccess
var _center := Vector2.ZERO
var _builds: Array = []


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return def


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	await _frames(5)
	var duels := int(_arg("duels", "50"))
	_rng.seed = int(_arg("seed", "1")) * 7919 + 13
	seed(_rng.seed)
	var path := _arg("out", "user://duels.jsonl")
	_out = FileAccess.open(path, FileAccess.WRITE)
	# a quiet world: no monster spawns, no wildlife, always midday
	for n in get_tree().root.get_children().back().get_children():
		if n is Spawner:
			n.set_process(false)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var me := Game.player
	_center = me.global_position + Vector2(0, -260)
	me.remove_from_group("creatures")   # the local player watches from the side, out of the fight
	me.process_mode = Node.PROCESS_MODE_DISABLED
	me.visible = false
	_builds = DuelKit.all_builds(DuelKit.CHARS if _arg("all", "") != "" else (["alien", "android", "human"] if _arg("scifi", "") != "" else DuelKit.MEDIEVAL_CHARS))
	if _arg("skilldmg", "") != "":
		await _skill_damage(_arg("char", ""))
		_out.close()
		get_tree().quit()
		return
	var started := Time.get_ticks_msec()
	for i in duels:
		var line := await _duel()
		_out.store_line(JSON.stringify(line))
		_out.flush()
		if (i + 1) % 25 == 0:
			print("duel %d / %d  (%.1fs real)" % [i + 1, duels, (Time.get_ticks_msec() - started) / 1000.0])
	_out.close()
	print("DUELSIM DONE: %d duels -> %s" % [duels, path])
	get_tree().quit()


func _clear_arena() -> void:
	var w := Game.world
	var cc := w.world_to_cell(_center)
	for y in range(cc.y - ARENA_R, cc.y + ARENA_R + 1):
		for x in range(cc.x - ARENA_R, cc.x + ARENA_R + 1):
			w.set_ground(Vector2i(x, y), Defs.G_GRASS)
			w.set_object(Vector2i(x, y), 0)


func _cleanup() -> void:
	## Take everyone out of the fight first, let leftover arrows, rains and traps run out,
	## and only then delete them (an arrow still flying must not find its shooter deleted).
	var gone := []
	for g in ["players", "allies", "undead_minions", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			if n != Game.player and not n in gone:
				gone.append(n)
				n.remove_from_group("creatures")
				n.visible = false
				n.process_mode = Node.PROCESS_MODE_DISABLED
				n.global_position += Vector2(0, 4000)
	await _frames(150)
	for n in gone:
		if is_instance_valid(n):
			n.queue_free()
	await _frames(2)


func _fighter(b: Dictionary, team: String, pos: Vector2) -> Player:
	var p := Player.new()
	p.team = team
	p.remote = true   # no camera, no keyboard/mouse: the bot drives it
	p.global_position = pos
	Game.world.ysort.add_child(p)
	DuelKit.apply(p, b, [], _rng)
	if b.order == "outrider" and _arg("nomount", "") != "" and p.kit != null:
		p.kit.toggle_mount()   # off the horse again
	return p


func _duel() -> Dictionary:
	_clear_arena()
	Game.time = Game.DAY_LENGTH * 0.5
	var ba: Dictionary = _builds[_rng.randi() % _builds.size()]
	var only := _arg("a_order", "")   # focus runs: side A is always this sub-class
	while only != "" and ba.order != only:
		ba = _builds[_rng.randi() % _builds.size()]
	var bb: Dictionary = _builds[_rng.randi() % _builds.size()]
	var a := _fighter(ba, "player", _center + Vector2(-START_GAP / 2.0, 0))
	var b := _fighter(bb, "raider", _center + Vector2(START_GAP / 2.0, 0))
	var bots := []
	for pair in [[a, b], [b, a]]:
		var bot := DuelBot.new()
		bot.foe = pair[1]
		bot.rng.seed = _rng.randi()
		bot.kite = _arg("nokite", "") == ""
		pair[0].add_child(bot)
		bots.append(bot)
	await _frames(2)
	var taken := [0.0, 0.0]
	var last := [a.hp, b.hp]
	var t := 0.0
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	while t < MAX_TIME and not a.dead and not b.dead:
		await get_tree().physics_frame
		t += dt
		for k in 2:
			var p: Player = a if k == 0 else b
			if p.hp < last[k]:
				taken[k] += last[k] - p.hp
			last[k] = p.hp
	var res := {
		"a": _desc(ba, a, bots[0], taken[0]), "b": _desc(bb, b, bots[1], taken[1]),
		"winner": "draw" if a.dead == b.dead else ("a" if b.dead else "b"),
		"time": snappedf(t, 0.01),
	}
	await _cleanup()
	return res


func _desc(build: Dictionary, p: Player, bot: DuelBot, taken: float) -> Dictionary:
	return {"char": build.char, "order": build.order, "main": build.main, "off": build.off,
		"weapon": p.inventory.slots[Player.SLOT_WEAPON]["id"], "element": p.element,
		"loadout": p.loadout.slice(0, 3), "hp_left": snappedf(maxf(0.0, p.hp) / p.max_hp, 0.001), "max_hp": snappedf(p.max_hp, 0.1),
		"dmg_taken": snappedf(taken, 0.1), "casts": bot.casts, "ults": bot.ults, "blood_price": bot.paid}


const SKIP_KINDS := ["stance", "barrier", "vault", "teleport", "kickback"]

func _skill_damage(char_filter: String) -> void:
	## --skilldmg=1 [--char=knight]: how much ONE use of every skill (and one basic attack) deals to a
	## standing level-30 player (a Trickster archer: no shields or barriers), per build. One JSON line each.
	var target_b := {"char": "archer", "order": "trickster", "main": "longbow", "off": "quiver"}
	for b in _builds:
		if char_filter != "" and b.char != char_filter:
			continue
		for id in [""] + DuelKit.skill_pool(b):
			var kind := "basic" if id == "" else String(Skills.DEFS[id].kind)
			if kind in SKIP_KINDS:
				continue
			_clear_arena()
			var gap := 30.0
			match kind:
				"line": gap = 60.0
				"dash", "blink": gap = 100.0
				"throw", "shot", "rain", "rune_trap": gap = 150.0
			var t := _fighter(target_b, "raider", _center + Vector2(gap / 2.0, 0))
			var a := _fighter(b, "player", _center + Vector2(-gap / 2.0, 0))
			if kind == "basic" and a.is_ranged():
				a.global_position = _center + Vector2(-75.0, 0)
				t.global_position = _center + Vector2(75.0, 0)
			await _frames(3)
			var hp0 := t.hp
			var low := t.hp
			if id == "":
				a.target = t
				for f in 180:
					await get_tree().physics_frame
					if t.hp < hp0:
						break
				low = t.hp
			else:
				var lo: Array[String] = [id, "", "", ""]
				a.loadout = lo
				a.cooldowns = [0.0, 0.0, 0.0, 0.0]
				a.cast(0, t.global_position)
				for f in 120:   # 2s: the hit plus the start of any bleed / burn
					await get_tree().physics_frame
					low = minf(low, t.hp)
			_out.store_line(JSON.stringify({"char": b.char, "order": b.order, "main": b.main, "off": b.off,
				"skill": id if id != "" else "(basic attack)", "kind": kind,
				"dmg": snappedf(hp0 - low, 0.1), "pct": snappedf((hp0 - low) / t.max_hp, 0.001), "target_hp": snappedf(t.max_hp, 0.1)}))
			await _cleanup()
