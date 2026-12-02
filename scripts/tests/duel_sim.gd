extends Node
## PvP balance lab: bot-vs-bot duels between random MEDIEVAL builds, as fast as the engine runs.
##   godot --headless --path . --fixed-fps 60 -- --duelsim --duels=200 --seed=1 --out=/tmp/duels_1.jsonl
## Every finished duel is written as one JSON line. tools/duel_sim.sh runs many of these in
## parallel and tools/duel_report.py turns the lines into win-rate tables.
##
## A build = character class + sub-class (order) + main weapon class + off-hand.
## Both fighters are identical in everything else (see _make_fighter): level 30 (the early-game
## battle cap), all 30 points in the sub-class, every weapon tree at level 25 (all skills learned
## and fully upgraded), the best common weapon of its class, the same armor.

const KNIGHT_MAINS := ["sword", "spear", "club", "axe", "dagger"]
const ARCHER_MAINS := ["shortbow", "longbow", "crossbow", "sling", "knife"]
const MAGE_MAINS := ["staff", "wand", "scepter", "ritual", "runes"]
const OFFHAND_ITEM := {"shield": "iron_shield", "quiver": "feather_quiver", "tome": "jungle_codex"}
const ARMOR := "iron_armor"
const LEVEL := 30
const ORDER_POINTS := 30
const WEAPON_LEVEL := 25
const START_GAP := 320.0      # px between the fighters at the start (outside every basic attack range)
const MAX_TIME := 120.0       # no kill after 2 minutes = draw
const THINK := 0.15           # bot reaction time: it re-decides every 0.15s
const CAST_GAP := 0.35        # at most one skill every 0.35s (human hands)
const ARENA_R := 40           # tiles of flat empty grass around the arena centre
const BLOOD_PRICE_GAP := 3.0  # Blood Knight bots pay health for a skill at most every 3s
const DEFENSIVE := ["block", "shield_wall", "reflect", "evasion", "parry", "brace"]
const SELF_BUFF := ["berserk", "barrage", "spellstorm", "eagle_eye", "arcane_surge", "blood_pact"]
const ESCAPES := ["vault", "teleport"]

var _rng := RandomNumberGenerator.new()
var _out: FileAccess
var _center := Vector2.ZERO
var _builds: Array = []
var _weapon_for := {}         # "<class>|1h" / "<class>|any" -> item id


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
	_make_builds()
	_pick_weapons()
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


func _make_builds() -> void:
	for o in ["bastion", "blood", "constellation"]:
		for m in KNIGHT_MAINS:
			_builds.append({"char": "knight", "order": o, "main": m, "off": ""})
			if m != "spear":   # every spear is two-handed
				_builds.append({"char": "knight", "order": o, "main": m, "off": "shield"})
	for o in ["sylph", "outrider", "trickster"]:
		for m in ARCHER_MAINS:
			_builds.append({"char": "archer", "order": o, "main": m, "off": "quiver"})
	for o in ["necromancer", "elemental", "chronomancer"]:
		for m in MAGE_MAINS:
			_builds.append({"char": "mage", "order": o, "main": m, "off": "" if m == "staff" else "tome"})


func _pick_weapons() -> void:
	## The best COMMON weapon of each class (no dungeon-only or rare drops), by damage per second.
	## With an off-hand it must be one-handed.
	for cls in KNIGHT_MAINS + ARCHER_MAINS + MAGE_MAINS:
		for hands in ["any", "1h"]:
			var best := ""
			var best_dps := -1.0
			for id in Items.defs:
				var d: Dictionary = Items.defs[id]
				if not d.get("weapon", false) or String(d.get("class", "")) != cls or d.get("dungeon", false) \
						or d.has("rarity") or Items.world_of(id) == "scifi" or d.get("world", "") == "scifi":
					continue
				if hands == "1h" and d.get("two_handed", false):
					continue
				var dps := float(d.get("damage", 1)) / float(d.get("attack_speed", 1.0))
				if dps > best_dps + 0.001 or (absf(dps - best_dps) <= 0.001 and d.size() < Items.defs[best].size()):
					best = id
					best_dps = dps
			_weapon_for["%s|%s" % [cls, hands]] = best


func _make_fighter(b: Dictionary, team: String, pos: Vector2) -> Player:
	var p := Player.new()
	p.team = team
	p.remote = true   # no camera, no keyboard/mouse: the bot drives it
	p.global_position = pos
	Game.world.ysort.add_child(p)
	p.become_class(String(b.char), String(b.main))
	p.level = LEVEL
	for cls in Skills.classes_for(String(b.char)):
		p.weapon_level[cls] = WEAPON_LEVEL
		for id in Skills.of_class(cls):
			p.skills_owned[id] = true
			if Skills.DEFS[id].kind != "passive":
				p.skill_ranks[id] = Skills.MAX_RANK
	p.orders[String(b.order)] = ORDER_POINTS
	var off := String(b.off)
	var weapon: String = _weapon_for["%s|%s" % [b.main, "1h" if off != "" else "any"]]
	p.inventory.slots[Player.SLOT_WEAPON] = {"id": weapon, "count": 1}
	p.inventory.slots[Player.SLOT_OFFHAND] = {"id": OFFHAND_ITEM[off], "count": 1} if off != "" else null
	p.inventory.slots[Player.SLOT_ARMOR] = {"id": ARMOR, "count": 1}
	for am in ["fire_arrows", "poison_arrows", "frost_arrows", "net_arrows", "tracer_arrows"]:
		p.inventory.add(am, 99)
	if b.order == "elemental":
		p.choose_element(["fire", "water", "air"][_rng.randi() % 3])
	if b.order == "necromancer":
		_necro_prep(p)
	# Q / W / E: 3 random actives from the weapons in hand (R is the sub-class ultimate)
	var pool := []
	for cls in [String(b.main), off]:
		if cls == "" or (cls == "quiver" and b.main == "knife"):   # special arrows need a bow, crossbow or sling
			continue
		for id in Skills.of_class(cls):
			if Skills.DEFS[id].kind != "passive":
				pool.append(id)
	pool.shuffle()
	var lo: Array[String] = []
	for id in pool.slice(0, 3):
		lo.append(String(id))
	while lo.size() < 3:
		lo.append("")
	lo.append("")
	p.loadout = lo
	p.cooldowns = [0.0, 0.0, 0.0, 0.0]
	p._ult_cd = 0.0
	p._apply_level_stats()
	p.hp = p.max_hp
	p._sync_companions()
	p.update_look()
	if b.order == "outrider" and p.kit != null and _arg("nomount", "") == "":
		p.kit.toggle_mount()
	return p


func _necro_prep(p: Player) -> void:
	## A Necromancer arrives with what the 5-minute staging would give it: 60 souls (3 raises)
	## and three strong level-25 kills to raise.
	var mk := p.kit as MageKit
	if mk == null:
		return
	mk.souls = 60
	for kind in ["werewolf", "black_bear", "dire_wolf"]:
		if not Monsters.MONSTERS.has(kind):
			continue
		var e := Spawner.spawn(kind, _center + Vector2(0, 2000), 25)
		mk._remember_kill(e)
		e.queue_free()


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


func _duel() -> Dictionary:
	_clear_arena()
	Game.time = Game.DAY_LENGTH * 0.5
	var ba: Dictionary = _builds[_rng.randi() % _builds.size()]
	var only := _arg("a_order", "")   # focus runs: side A is always this sub-class
	while only != "" and ba.order != only:
		ba = _builds[_rng.randi() % _builds.size()]
	var bb: Dictionary = _builds[_rng.randi() % _builds.size()]
	var a := _make_fighter(ba, "player", _center + Vector2(-START_GAP / 2.0, 0))
	var b := _make_fighter(bb, "raider", _center + Vector2(START_GAP / 2.0, 0))
	await _frames(2)
	var bots := [_bot_state(a, b), _bot_state(b, a)]
	var t := 0.0
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	while t < MAX_TIME and not a.dead and not b.dead:
		await get_tree().physics_frame
		t += dt
		for s in bots:
			_track(s)
			_bot(s, dt)
	var res := {
		"a": _desc(ba, a, bots[0]), "b": _desc(bb, b, bots[1]),
		"winner": "draw" if a.dead == b.dead else ("a" if b.dead else "b"),
		"time": snappedf(t, 0.01),
	}
	await _cleanup()
	return res


func _desc(build: Dictionary, p: Player, s: Dictionary) -> Dictionary:
	return {"char": build.char, "order": build.order, "main": build.main, "off": build.off,
		"weapon": p.inventory.slots[Player.SLOT_WEAPON]["id"], "element": p.element,
		"loadout": p.loadout.slice(0, 3), "hp_left": snappedf(maxf(0.0, p.hp) / p.max_hp, 0.001), "max_hp": snappedf(p.max_hp, 0.1),
		"dmg_taken": snappedf(s.taken, 0.1), "casts": s.casts, "ults": s.ults, "blood_price": s.paid}


func _bot_state(p: Player, foe: Player) -> Dictionary:
	return {"p": p, "foe": foe, "think": _rng.randf() * THINK, "cast": 0.0, "retreat": 0.0, "pay": 0.0,
		"casts": {}, "ults": 0, "paid": 0, "taken": 0.0, "last_hp": p.hp}


func _track(s: Dictionary) -> void:
	var p: Player = s.p
	if p.hp < s.last_hp:
		s.taken += s.last_hp - p.hp
	s.last_hp = p.hp


func _bot(s: Dictionary, dt: float) -> void:
	var p: Player = s.p
	var foe: Player = s.foe
	if p.dead or foe.dead:
		return
	s.think -= dt
	s.cast -= dt
	s.retreat -= dt
	s.pay -= dt
	if s.think > 0.0:
		return
	s.think = THINK
	var dist := p.global_position.distance_to(foe.global_position)
	# --- movement: melee walks in and swings (the game's own right-click attack);
	#     ranged stands at its range and shoots, and backs off from a melee fighter that gets close
	if p.is_ranged() and not foe.is_ranged() and dist < p.reach() * 0.45 and s.retreat <= -0.4 and p.can_move():
		p.target = null
		p.move_to(p.global_position + (p.global_position - foe.global_position).normalized() * 90.0)
		s.retreat = 0.5
	elif s.retreat <= 0.0 and p.target != foe:
		p.target = foe
		p._windup = -1.0
	# --- skills
	if s.cast <= 0.0:
		var slots := [0, 1, 2]
		slots.shuffle()
		for i in slots:
			var id: String = p.loadout[i]
			if id == "":
				continue
			var ready: bool = p.cooldowns[i] <= 0.0
			var pay := false
			if not ready:   # Blood Knight: pay health for an attack skill on cooldown
				pay = p.has_milestone("blood_price") and s.pay <= 0.0 and p.hp > p.max_hp * 0.7 \
					and not Skills.DEFS[id].kind in ["stance", "barrier", "vault", "teleport"]
				if not pay:
					continue
			if not _wants(p, foe, id, dist):
				continue
			if p.cast(i, _aim(p, foe, id, dist)):
				s.casts[id] = int(s.casts.get(id, 0)) + 1
				s.cast = CAST_GAP
				if pay:
					s.paid += 1
					s.pay = BLOOD_PRICE_GAP
				break
	# --- ultimate (R)
	if p._ult_cd <= 0.0 and s.cast <= 0.0 and _wants_ult(p, foe, dist):
		if p.cast(3, foe.global_position):
			s.ults += 1
			s.cast = CAST_GAP


func _range_of(d: Dictionary, fallback: float) -> float:
	for k in ["range", "length"]:
		if d.has(k):
			return float(d[k])
	return fallback


func _wants(p: Player, foe: Player, id: String, dist: float) -> bool:
	var d := Skills.ranked(id, p.skill_rank(id))
	var foe_reach := foe.reach() + 24.0
	match String(d.kind):
		"arc", "launch", "multi_arc":
			return dist <= float(d.get("radius", 44.0)) + 14.0
		"around":
			return dist <= float(d.get("radius", 60.0)) + 6.0
		"line":
			return dist <= float(d.get("length", 110.0))
		"dash":
			return dist > 45.0 and dist <= float(d.get("distance", 120.0)) + float(d.get("radius", 30.0))
		"blink":
			return dist <= float(d.get("range", 200.0))
		"throw", "shot", "rain", "rune_trap":
			return dist <= _range_of(d, 250.0) * 0.95
		"vault", "teleport":
			if p.is_ranged() or p.char_class == "mage":   # escape a melee fighter
				return not foe.is_ranged() and dist < 70.0
			return dist > p.reach() + 60.0 and dist < float(d.get("distance", 110.0)) + 60.0   # melee: jump in
		"kickback":
			return dist < 60.0
		"barrier":
			return dist < 320.0 and p.hp < p.max_hp * 0.85
		"stance":
			if id in DEFENSIVE:
				return dist <= foe_reach
			if id == "whirlwind":
				return dist <= float(d.get("radius", 50.0)) + 10.0
			return dist <= p.reach() + 20.0
	return dist <= 250.0


func _aim(p: Player, foe: Player, id: String, dist: float) -> Vector2:
	var d := Skills.ranked(id, p.skill_rank(id))
	var at := foe.global_position
	if String(d.kind) in ESCAPES and (p.is_ranged() or p.char_class == "mage"):
		return p.global_position + (p.global_position - at).normalized() * 150.0
	if d.has("speed") and float(d.speed) > 0.0:   # lead moving targets (a perfect aim)
		at += foe.velocity * (dist / float(d.speed))
	return at


func _wants_ult(p: Player, foe: Player, dist: float) -> bool:
	var u := p.current_ultimate()
	if u.is_empty() or u.get("passive", false) or u.get("choose", false):
		return false
	match String(u.id):
		"rewind":
			return p.hp < p.max_hp * 0.45
		"call_the_hunt", "greater_raise_dead", "raise_dead", "fairy_court":
			return dist < 320.0
		"bloodletting":
			return dist <= p.reach() + 40.0
	return dist <= 220.0
