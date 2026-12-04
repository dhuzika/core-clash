class_name DuelBot
extends Node
## A bot that plays a Player in a 1v1 (Arena vs Bot, and the PvP balance lab).
## Add it as a child of the Player it drives; `foe` is who it fights.
##
## How it plays:
##   - re-decides every THINK seconds (reaction time) and uses at most one skill every CAST_GAP
##   - melee walks in and attacks (the game's own right-click attack)
##   - ranged kites: shoots, then steps between shots (sideways, back when too close, in when too
##     far) so it's always moving; with a kit that shoots on the move (mounted, Kiting) it never stops
##   - attack skills only when the foe is inside that skill's range; projectiles lead a moving
##     target (perfect aim)
##   - Block / Evasion / Shield Wall / Reflect / Parry / Brace when the foe can hit it;
##     healing shields under 85% health
##   - dashes and vaults: melee jumps in, ranged and mages escape a melee fighter
##   - the ultimate when the foe is in range (Rewind is kept for under 45% health)
##   - Blood Knight: pays Blood Price for an attack skill on cooldown (every 3s at most, above 70% health)

const DEFENSIVE := ["block", "shield_wall", "reflect", "evasion", "parry", "brace"]
const ESCAPES := ["vault", "teleport"]
const BLOOD_PRICE_GAP := 3.0

var foe: Player
var think_time := 0.15    # THINK: reaction time
var cast_gap := 0.35      # CAST_GAP: at most one skill this often
var delay := 0.0          # seconds to wait before it starts (arena countdown)
var guard_point := Vector2.INF   # Raid vs Bot: the defender stays home; it only fights a foe within
var guard_radius := 0.0          # guard_radius of this point, and walks back to it otherwise
var rng := RandomNumberGenerator.new()
var kite := true                 # ranged: step between shots (off = stand and shoot, the old bot)
const KITE_KEEP := 0.75          # the distance it keeps: this share of its range
const KITE_STEP := 70.0          # px per step

# what it did (the balance lab reads these)
var casts := {}           # skill id -> times cast
var ults := 0
var paid := 0             # Blood Price uses
var potions := 0          # healing potions drunk

var p: Player
var _think := 0.0
var _cast := 0.0
var _retreat := 0.0
var _pay := 0.0
var _opened := {}
var _strafe := 1.0       # which way it circles (flips now and then, and when blocked)
var _flip_t := 0.0   # doors it opened (closed again behind it)


func _ready() -> void:
	p = get_parent() as Player
	_think = rng.randf() * think_time


func _physics_process(dt: float) -> void:
	if p == null or not is_instance_valid(foe) or p.dead or foe.dead:
		return
	if delay > 0.0:
		delay -= dt
		return
	_think -= dt
	_cast -= dt
	_retreat -= dt
	_pay -= dt
	if _think > 0.0:
		return
	_think = think_time
	_doors()
	if p.hp < p.max_hp * 0.4 and p._heal_cd <= 0.0 and not p.has_status("blind"):   # drinks like a player would
		var before := p.hp
		p.quick_potion()
		if p.hp > before:
			potions += 1
	var dist := p.global_position.distance_to(foe.global_position)
	if guard_point != Vector2.INF and foe.global_position.distance_to(guard_point) > guard_radius:
		p.target = null   # the raider is outside: back to the core
		if p.global_position.distance_to(guard_point) > 28.0 and not p.is_moving():
			p.move_to(guard_point)
		return
	# --- movement
	if not kite and p.is_ranged() and not foe.is_ranged() and dist < p.reach() * 0.45 and _retreat <= -0.4 and p.can_move():
		p.target = null
		p.move_to(p.global_position + (p.global_position - foe.global_position).normalized() * 90.0)
		_retreat = 0.5
	elif _retreat <= 0.0 and _kite(dist):
		pass
	elif _retreat <= 0.0 and p.target != foe:
		p.target = foe
		p._windup = -1.0
	# --- skills
	if _cast <= 0.0:
		var slots := [0, 1, 2]
		slots.shuffle()
		for i in slots:
			var id: String = p.loadout[i]
			if id == "":
				continue
			var pay := false
			if p.cooldowns[i] > 0.0:   # Blood Knight: pay health for an attack skill on cooldown
				pay = p.has_milestone("blood_price") and _pay <= 0.0 and p.hp > p.max_hp * 0.7 \
					and not Skills.DEFS[id].kind in ["stance", "barrier", "vault", "teleport"]
				if not pay:
					continue
			if not wants(id, dist):
				continue
			if p.cast(i, aim(id, dist)):
				casts[id] = int(casts.get(id, 0)) + 1
				_cast = cast_gap
				if pay:
					paid += 1
					_pay = BLOOD_PRICE_GAP
				break
	# --- ultimate (R)
	if p._ult_cd <= 0.0 and _cast <= 0.0 and wants_ult(dist):
		if p.cast(3, foe.global_position):
			ults += 1
			_cast = cast_gap


func _kite(dist: float) -> bool:
	## Ranged: shoot when the shot is ready, step in between. Returns false when it should just
	## chase (out of range or no line of sight: the game's own walking takes it there).
	if not kite or not p.is_ranged() or not p.can_move():
		return false
	var r := p.reach()
	if dist > r * 0.95 or not p._sight_clear(foe):
		return false
	var on_move: bool = p.kit != null and p.kit.can_shoot_moving()
	var wd := p.weapon_def()
	var heavy: bool = p.heavy_gun()   # minigun / flamethrower fire on the move by themselves
	if not heavy and float(wd.get("attack_speed", 1.0)) < 0.55:
		# fast weapons (SMG, minigun spin-up, flamethrower) lose too much stepping between shots:
		# they stand and fire, and only back off when a melee fighter is right on top of them
		if r > 220.0 and not foe.is_ranged() and dist < r * 0.4 and _retreat <= -0.6:   # a flamethrower never backs off: that IS its range
			p.target = null
			p.move_to(p.global_position + (p.global_position - foe.global_position).normalized() * KITE_STEP)
			_retreat = 0.35
		elif _retreat <= 0.0 and p.target != foe:
			p.target = foe
			p._windup = -1.0
		return true
	var ready: bool = p._attack_cd <= think_time or p._windup >= 0.0
	if ready and not on_move and not heavy:   # stand for the shot (the windup is short)
		if p.target != foe:
			p.target = foe
			p._windup = -1.0
		return true
	_flip_t -= think_time
	if _flip_t <= 0.0:
		_flip_t = rng.randf_range(1.0, 2.5)
		if rng.randf() < 0.5:
			_strafe = -_strafe
	var away := (p.global_position - foe.global_position).normalized()
	var side := away.orthogonal() * _strafe
	var keep := r * KITE_KEEP
	var v := side
	if dist < keep * 0.85:
		v = (away * 1.3 + side * 0.5).normalized()
	elif dist > keep * 1.15:
		v = (-away * 0.6 + side).normalized()
	if on_move and not heavy:
		if p.target != foe:
			p.target = foe
	else:
		p.target = null
	if not p.move_to(p.global_position + v * KITE_STEP):
		_strafe = -_strafe   # a wall: the other way
		p.move_to(p.global_position + (away * 0.5 - side).normalized() * KITE_STEP)
	return true


func _doors() -> void:
	## Raid vs Bot: opens its own door when it walks into it, and closes it again behind itself.
	if p.own_doors.is_empty():
		return
	var w := Game.world
	var here := w.world_to_cell(p.global_position)
	for c in p.own_doors:
		var od := Defs.obj(w.get_object(c))
		var near: bool = maxi(absi(c.x - here.x), absi(c.y - here.y)) <= 1
		if near and p.is_moving() and od.get("block", false) and od.has("use"):
			w.set_object(c, int(od.use))
			_opened[c] = true
		elif _opened.has(c) and not near and maxi(absi(c.x - here.x), absi(c.y - here.y)) >= 3:
			if od.has("use") and not od.get("block", false) and Defs.obj(int(od.use)).get("block", false):
				if w.creatures_overlapping(Rect2(Vector2(c * World.TS), Vector2(World.TS, World.TS))):
					continue
				w.set_object(c, int(od.use))
			_opened.erase(c)


static func _range_of(d: Dictionary, fallback: float) -> float:
	for k in ["range", "length"]:
		if d.has(k):
			return float(d[k])
	return fallback


func _escaper() -> bool:
	return p.is_ranged() or p.char_class == "mage"


func wants(id: String, dist: float) -> bool:
	var d := Skills.ranked(id, p.skill_rank(id))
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
			if _escaper():
				return not foe.is_ranged() and dist < 70.0
			return dist > p.reach() + 60.0 and dist < float(d.get("distance", 110.0)) + 60.0
		"kickback":
			return dist < 60.0
		"barrier":
			return dist < 320.0 and p.hp < p.max_hp * 0.85
		"stance":
			if id in DEFENSIVE:
				return dist <= foe.reach() + 24.0
			if id == "whirlwind":
				return dist <= float(d.get("radius", 50.0)) + 10.0
			return dist <= p.reach() + 20.0
	return dist <= 250.0


func aim(id: String, dist: float) -> Vector2:
	var d := Skills.ranked(id, p.skill_rank(id))
	var at := foe.global_position
	if String(d.kind) in ESCAPES and _escaper():
		return p.global_position + (p.global_position - at).normalized() * 150.0
	if d.has("speed") and float(d.speed) > 0.0:
		at += foe.velocity * (dist / float(d.speed))
	return at


func wants_ult(dist: float) -> bool:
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
