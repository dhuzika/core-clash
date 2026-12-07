class_name Enemy
extends Creature
## A monster driven entirely by its entry in Monsters.MONSTERS.
## Every attack has a wind-up with a warning shape; its direction / target locks
## when the wind-up starts, so moving out of the shape avoids the hit.

var kind := "slime"
var def: Dictionary
var state := "idle"      # sleep idle chase windup lunging recover flee retreat
var hostile := false
var group_id := 0
var home := Vector2.INF  # camp guards stay near home
var attack: Dictionary = {}
var attack_dir := Vector2.RIGHT
var attack_target := Vector2.ZERO
var heal_target: Enemy = null

var _state_t := 0.0
var _think := 0.0
var _cds: Array = []
var _lunge_hit := false
var _lunge_t := 0.0
var _regen_block := 0.0
var _enraged := false
var _quill_cd := 0.0
var _tele_cd := 0.0
var _base_speed := 100.0
var _last_attacker: Creature = null
var _far_t := 0.0
var _alert_t := 0.0   # recently angered: chases from farther away
var territory := Vector2.ZERO   # where it lives; it won't chase you far from here
var _lost_t := 0.0             # how long it hasn't seen you while chasing
var _ignore_t := 0.0           # just gave up: won't re-aggro for a moment
var _circle_t := 0.0
var launched_t := 0.0          # flying from a Launch: stunned if it hits something
const LEASH_TILES := 16.0          # how far a chase drags a monster from its territory before it gives up
const GUARD_LEASH_TILES := 20.0
const LOST_SIGHT_TIME := 7.0       # seconds out of sight before it gives up
const DROP_DIST := 1400.0          # this far away it always gives up
const DROP_AGGRO_MULT := 2.8       # ... or past aggro range x this once it's calmed down
const MAX_MELEE_ATTACKERS := 2
const MAX_RANGED_ATTACKERS := 2
var _indicator: Node2D
static var _group_counter := 0
# dungeons
var elite := false
var self_destructed := false   # an exploding enemy that went off (no Volatile Charge from a Bomb Bot that blew up)
var dungeon_id := -1
var carries_key := false
var summoned: Array = []
var spawned_by_monster := false   # summoned / split off another monster: gives only a little xp (no xp farming)
const SPAWNED_XP := 0.1
var _phase := 0
var _phases_done: Array = []
var _invuln := 0.0
var _block_msg_t := 0.0


func _ready() -> void:
	def = Monsters.get_def(kind)
	if level <= 0:
		level = int(def.lvl[0])
	level = Monsters.clamp_level(def, level)
	display_name = def.name
	max_hp = Monsters.hp_at(def, level)
	hp = max_hp
	_base_speed = float(def.speed)
	speed = _base_speed
	radius = float(def.get("radius", 9.0))
	if def.has("tints") and tint == Color.WHITE:
		var t: Array = def.tints[randi() % def.tints.size()]
		tint = Color(t[0], t[1], t[2])
	_setup_body("res://assets/creatures/%s.png" % def.get("sheet", kind), 4, float(def.get("scale", 1.0)))
	add_to_group("enemies")
	hostile = def.get("temper", "hostile") == "hostile"
	for a in def.get("attacks", []):
		_cds.append(randf_range(0.0, float(a.get("cd", 0.0)) * 0.5))
	_think = randf_range(0.5, 2.0)
	territory = global_position
	_indicator = AttackIndicator.new()
	_indicator.enemy = self
	_indicator.z_as_relative = false
	_indicator.z_index = -3
	add_child(_indicator)
	if elite:
		max_hp = roundf(max_hp * 2.2)
		hp = max_hp
		set_sprite_scale(float(def.get("scale", 1.0)) * 1.2)
		if tint == Color.WHITE:
			tint = Color(1.25, 1.1, 0.7)
		sprite.modulate = tint
		display_name = "Elite " + display_name
	var dis = _trait("disguise")
	if dis != null:
		disguised = true
		state = "sleep"
		if dis is Dictionary:
			sprite.texture = load("res://assets/creatures/%s.png" % dis.sheet)
			display_name = String(dis.get("name", display_name))
		else:
			sprite.texture = load("res://assets/creatures/ent_sleeping.png")
			set_sprite_scale(2.0)
	var lt = _trait("light")
	if lt != null:
		var l := PointLight2D.new()
		l.texture = Game.light_texture()
		l.texture_scale = 0.5
		l.color = Color(lt[0], lt[1], lt[2])
		l.set_meta("base_energy", 0.8)
		l.add_to_group("world_lights")
		add_child(l)
	if _trait("boss") != null:
		add_to_group("bosses")


func _trait(n: String) -> Variant:
	return def.get("traits", {}).get(n)


func _dmg(mult: float = 1.0) -> float:
	var d := Monsters.dmg_at(def, level) * mult * buff_mult * randf_range(0.85, 1.15)
	var pl := nearest_player()
	if pl != null and not spawned_by_player():
		d *= 1.0 + Monsters.level_gap(level, pl.level)
	if _poison_t > 0.0 and _killer() and _killer().has_milestone("neurotoxin"):
		d *= 0.8
	if has_status("weaken"):   # Hex, Curse of Weakness
		d *= 0.85
	if has_status("inked"):    # Ink Storm: blinded by ink
		d *= 0.6
	return d


func poison(dps: float, t: float) -> void:
	var pl := _killer()
	if pl and pl.has_milestone("toxic_mastery"):
		dps *= 1.3
		add_status("slow", minf(t, 2.0))
	if pl:
		dps *= 1.0 + pl.order_minor("poison_dmg")
		if pl.kit != null:
			dps *= pl.kit.dot_mult()
	super(dps, t)


# ================================================================ brain
func _pick_target(pl: Player) -> Creature:
	## Usually the knight — but a taunting star bear nearby, or an ally that hit us, takes over.
	for a in get_tree().get_nodes_in_group("allies"):
		if a.taunt and not a.dead and global_position.distance_to(a.global_position) < 170.0 and a.team != team:
			return a
	if is_instance_valid(_last_attacker) and _last_attacker is Ally and not _last_attacker.dead \
			and global_position.distance_to(_last_attacker.global_position) < 300.0:
		return _last_attacker
	return pl


func nearest_player() -> Player:
	## The closest living player (in a 1v1 there are two in the world).
	var best: Player = null
	var bd := 1e12
	for pp in get_tree().get_nodes_in_group("players"):
		if pp.dead:
			continue
		var d2: float = global_position.distance_squared_to(pp.global_position)
		if d2 < bd:
			bd = d2
			best = pp
	return best if best != null else Game.player


# The player behind a hit: the player themselves, or whoever summoned the ally.
func _player_behind(attacker: Creature) -> Player:
	if not is_instance_valid(attacker):
		return null
	if attacker is Player:
		return attacker
	var op = attacker.get("owner_player")
	return op if op is Player and is_instance_valid(op) else null


func spawned_by_player() -> bool:
	return team != "monster"


func _killer() -> Player:
	return _last_attacker if is_instance_valid(_last_attacker) and _last_attacker is Player else Game.player


func _after_physics(delta: float) -> void:
	var pl := nearest_player()
	if pl == null:
		return
	var dpl := pl.global_position.distance_to(global_position)
	var p: Creature = _pick_target(pl)
	var to_p := p.global_position - global_position
	var d := to_p.length()
	if home == Vector2.INF and _trait("epic") == null:   # (epics come and go with the EpicHunt event)
		# roaming monsters out of sight for a while make room for new ones
		_far_t = _far_t + delta if dpl > 430.0 and state in ["idle", "flee"] else 0.0
		if dpl > 820.0 or _far_t > 25.0:
			queue_free()
			return
	for i in _cds.size():
		_cds[i] -= delta
	_quill_cd -= delta
	_tele_cd -= delta
	_invuln -= delta
	_block_msg_t -= delta
	_alert_t -= delta
	_ignore_t -= delta
	_traits_tick(delta)
	_thorns_tick(delta)
	if launched_t > 0.0:
		launched_t -= delta
		if _forced_t > 0.0 and last_moved < 2.0:
			launched_t = 0.0
			_forced_t = 0.0
			add_status("stun", 2.0)
			take_damage(Monsters.dmg_at(def, level), _killer())
			Effect.burst(global_position, Color(0.9, 0.8, 0.6), 18.0)
	if dead or has_status("stun"):
		if has_status("stun"):
			stop()
		return
	var aggro := float(def.get("aggro", 200.0))
	_state_t -= delta
	if has_status("blind"):
		if state in ["chase", "alert", "windup", "recover", "retreat"]:
			state = "idle"
			stop()
			_think = 0.0
		if state == "idle":
			_think -= delta
			if _think <= 0.0:   # stumbles about
				_think = randf_range(0.6, 1.4)
				move_to(global_position + Vector2.from_angle(randf() * TAU) * 50.0)
			return
	match state:
		"sleep":
			var dis = _trait("disguise")
			var wake_d: float = float(dis.get("wake", 85.0)) if dis is Dictionary else 85.0
			if not p.dead and d < wake_d:
				_wake()
		"idle":
			speed = _base_speed * 0.45
			if def.temper == "passive" and not p.dead and d < 75.0:
				_flee(3.0)
				return
			if hostile and not p.dead and _ignore_t <= 0.0 and d < notice_range() and _sees(p):
				state = "alert"
				_state_t = float(def.get("alert", 0.9))

				stop()
				return
			_think -= delta
			if _think <= 0.0:
				_think = randf_range(2.0, 5.0)
				var lure = Game.world.nearest_lure_for(kind, global_position, 16.0 * World.TS)
				if lure != null:
					_think = randf_range(0.8, 1.6)
					speed = _base_speed * 0.8
					move_to(lure + Vector2(randf_range(-24, 24), randf_range(-24, 24)))
				elif home != Vector2.INF and global_position.distance_to(home) > 6.0 * World.TS:
					move_to(home)
				elif randf() < 0.75:
					# roam: long lazy walks, so creatures drift across the land
					var dir := Vector2.from_angle(randf() * TAU)
					move_to(global_position + dir * randf_range(60.0, 200.0))
		"alert":
			# "?" — it has noticed you and is deciding. Back off or hide and it calms down.
			face_toward(p.global_position)
			if p.dead or d > notice_range() * 1.35 or not _sees(p):
				state = "idle"
				_think = randf_range(1.0, 2.0)
				return
			if _state_t <= 0.0:
				engage()
		"returning":
			# gave up the chase: walks home, heals up, ignores you for a bit
			speed = _base_speed * 1.2
			hp = minf(max_hp, hp + max_hp * 0.12 * delta)
			if global_position.distance_to(territory) < 1.5 * World.TS or not is_moving():
				if global_position.distance_to(territory) >= 1.5 * World.TS and not move_to(territory):
					territory = global_position
				else:
					hp = max_hp
					state = "idle"
					_think = randf_range(1.0, 3.0)
		"flee":
			speed = _base_speed * 1.15
			if _state_t <= 0.0 and (def.temper == "passive" or not _low_hp_flee()):
				state = "idle" if def.temper != "neutral" or not hostile else "chase"
				return
			_think -= delta
			if _think <= 0.0 or not is_moving():
				_think = 0.5
				var away := (global_position - p.global_position).normalized()
				move_to(global_position + away.rotated(randf_range(-0.6, 0.6)) * 140.0)
		"chase":
			speed = _base_speed
			var can_see := _sees(p)
			_lost_t = 0.0 if can_see else _lost_t + delta
			var leash := (GUARD_LEASH_TILES if home != Vector2.INF else LEASH_TILES) * World.TS
			var too_far := global_position.distance_to(territory) > leash and _alert_t <= 4.0
			if _trait("boss") != null and _trait("champion") == null:   # lair champions give up like camp guards
				too_far = false
				_lost_t = 0.0
				_alert_t = 8.0
			if p.dead or d > DROP_DIST or too_far or _lost_t > LOST_SIGHT_TIME or (d > aggro * DROP_AGGRO_MULT and _alert_t <= 0.0):
				give_up()
				return
			# only a couple of monsters attack at once; the rest circle and wait for an opening
			if not _has_attack_slot(p):
				_circle(p, delta)
				return
			if _try_attack(p, d):
				return
			var ka = _trait("keep_away")
			if ka != null and d < float(ka) and can_see:
				move_to(global_position - to_p.normalized() * 70.0)
				return
			_think -= delta
			if _think <= 0.0 or not is_moving():
				_think = 0.35
				move_to(p.global_position)
		"windup":
			if heal_target != null and not is_instance_valid(heal_target):
				heal_target = null
			if _state_t <= 0.0:
				_release()
		"lunging":
			_lunge_t += delta
			if attack.get("type") == "leap":
				if _forced_t <= 0.0:
					collision_mask = 1
					_land_leap(p)
				return
			if not _lunge_hit and not p.dead and in_reach(p, 2.0):
				_lunge_hit = true
				var ld := _dmg(float(attack.get("dmg", 1.0)))
				p.take_damage(ld, self)
				_apply_effect(p, attack)
				if attack.has("lifesteal"):
					heal(ld * float(attack.lifesteal))
			if attack.get("type") == "charge" and _lunge_t > 0.08 and last_moved < float(attack.speed) * delta * 0.35:
				_forced_t = 0.0
				add_status("stun", float(attack.get("stun", 2.0)))  # ran into something!
				Effect.burst(global_position, Color(0.8, 0.8, 0.7), 18.0)
				_recover()
				return
			if _forced_t <= 0.0:
				_recover()
		"recover":
			if _state_t <= 0.0:
				state = "chase"
		"retreat":
			if _state_t <= 0.0:
				state = "chase"
			elif not is_moving():
				move_to(global_position - to_p.normalized() * 80.0)


func notice_range() -> float:
	var r := float(def.get("notice", float(def.get("aggro", 200.0)) * 0.62))
	return r


func _sees(p: Creature) -> bool:
	## Trees, rocks and walls block their view.
	return Game.world.line_clear(global_position, p.global_position, 2.0)


func give_up(ignore: float = 4.0) -> void:
	state = "returning"
	_ignore_t = ignore
	_lost_t = 0.0
	if def.temper == "neutral":
		hostile = false
	Game.float_text(global_position + Vector2(0, -36), "...", Color(0.8, 0.8, 0.8))
	if not move_to(home if home != Vector2.INF else territory):
		territory = global_position


func _has_attack_slot(p: Creature) -> bool:
	var ranged := _trait("keep_away") != null
	var busy := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead or not e.state in ["chase", "windup", "lunging", "recover", "retreat"]:
			continue
		if (e._trait("keep_away") != null) != ranged:
			continue
		if e.global_position.distance_to(p.global_position) < 420.0:
			busy.append(e)
	if busy.size() <= (MAX_RANGED_ATTACKERS if ranged else MAX_MELEE_ATTACKERS):
		return true
	# whoever is already mid-attack keeps the slot, then the closest ones
	busy.sort_custom(func(a, b):
		var aa: int = 0 if a.state in ["windup", "lunging", "recover"] else 1
		var bb: int = 0 if b.state in ["windup", "lunging", "recover"] else 1
		if aa != bb:
			return aa < bb
		return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	return busy.find(self) < (MAX_RANGED_ATTACKERS if ranged else MAX_MELEE_ATTACKERS)


func _circle(p: Creature, delta: float) -> void:
	## Waiting for an opening: keep a respectful distance and drift around you.
	speed = _base_speed * 0.6
	face_toward(p.global_position)
	_circle_t -= delta
	if _circle_t <= 0.0 or not is_moving():
		_circle_t = randf_range(0.6, 1.2)
		var away := (global_position - p.global_position)
		if away.length() < 1.0:
			away = Vector2.RIGHT
		var spot := p.global_position + away.normalized().rotated(randf_range(-0.6, 0.6)) * randf_range(85.0, 120.0)
		move_to(spot)


func engage() -> void:
	if dead or state in ["chase", "windup", "lunging", "recover"]:
		return
	if state == "sleep":
		_wake()
		return
	if state != "alert":
		pass
	hostile = true
	state = "chase"
	_think = 0.0
	_alert_t = 8.0
	_lost_t = 0.0
	Game.float_text(global_position + Vector2(0, -38), "!", Color(1, 0.3, 0.25))


func alert_group() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.dead:
			continue
		var dist: float = global_position.distance_to(e.global_position)
		var same_group: bool = group_id != 0 and e.group_id == group_id
		if (same_group and dist < 360.0) or (dist < 240.0 and e.kind == kind and def.temper != "passive"):
			if true:
				if e.def.temper == "passive":
					e._flee(3.0)
				else:
					e.engage()


func _flee(t: float) -> void:
	state = "flee"
	_state_t = t
	_think = 0.0


func _wake() -> void:
	disguised = false
	sprite.texture = load("res://assets/creatures/%s.png" % def.get("sheet", kind))
	set_sprite_scale(float(def.get("scale", 1.0)) * (1.2 if elite else 1.0))
	var dis = _trait("disguise")
	display_name = ("Elite " if elite else "") + String(def.name)
	if dis is Dictionary:
		Game.float_text(global_position + Vector2(0, -50), "!!", Color(1, 0.4, 0.3))
		Game.message(String(dis.get("msg", "It was alive!")), Color(1, 0.55, 0.35))
	else:
		Game.float_text(global_position + Vector2(0, -50), "The tree awakens!", Color(0.6, 1, 0.5))
		Game.message("A tree was an Ent all along!", Color(0.6, 1, 0.5))
	hostile = true
	state = "recover"
	_state_t = 0.6


# ---------------------------------------------------------------- attacks
func _try_attack(p: Creature, d: float) -> bool:
	var attacks: Array = def.get("attacks", [])
	for i in attacks.size():
		var a: Dictionary = attacks[i]
		if _cds[i] > 0.0 or int(a.get("phase", 0)) > _phase:
			continue
		match a.type:
			"summon":
				summoned = summoned.filter(func(e): return is_instance_valid(e) and not e.dead)
				if summoned.size() >= int(a.get("max", 4)):
					continue
			"heal":
				var hurt := _hurt_ally(float(a.range))
				if hurt == null:
					continue
				heal_target = hurt
			"howl":
				if _allies_near(float(a.radius)) == 0:
					continue
			_:
				if d > float(a.trigger) + p.radius:
					continue
				if a.type in ["shoot", "lunge", "charge"] and not Game.world.line_clear(global_position, p.global_position, 3.0):
					continue
		_cds[i] = float(a.get("cd", 0.0))
		_start_windup(a, p)
		return true
	return false


var _atk_target: Creature = null


func _start_windup(a: Dictionary, p: Creature) -> void:
	stop()
	_atk_target = p
	attack = a
	attack_dir = (p.global_position - global_position).normalized()
	attack_target = p.global_position
	face_toward(global_position + attack_dir)
	state = "windup"
	_state_t = float(a.windup)


func _release() -> void:
	var p: Creature = _atk_target if is_instance_valid(_atk_target) and not _atk_target.dead else nearest_player()
	var a := attack
	match a.type:
		"lunge", "charge":
			state = "lunging"
			_lunge_hit = false
			_lunge_t = 0.0
			force_move(attack_dir * float(a.speed), float(a.time))
			return
		"bite":
			var to_p := p.global_position - global_position
			if not p.dead and to_p.length() <= float(a.reach) + p.radius \
					and absf(rad_to_deg(attack_dir.angle_to(to_p))) <= float(a.cone):
				var bd := _dmg(float(a.get("dmg", 1.0)))
				p.take_damage(bd, self)
				_apply_effect(p, a)
				if a.has("lifesteal"):
					heal(bd * float(a.lifesteal))
			Effect.burst(global_position + attack_dir * 24.0, Color(1, 0.5, 0.4), 12.0)
			if _trait("hit_run") != null:
				state = "retreat"
				_state_t = float(_trait("hit_run"))
				move_to(global_position - attack_dir * 90.0)
				return
		"shoot":
			_shoot(a, attack_dir)
		"spray":
			var cnt := int(a.count)
			var spread := deg_to_rad(float(a.get("spread", 360.0)))
			var base := attack_dir.angle()
			for i in cnt:
				var ang: float
				if spread >= TAU - 0.01:
					ang = base + TAU * i / cnt
				else:
					ang = base - spread * 0.5 + spread * (float(i) / maxf(1.0, cnt - 1.0))
				_shoot(a, Vector2.from_angle(ang))
		"leap":
			state = "lunging"
			_lunge_t = 0.0
			collision_mask = 0
			var to := attack_target - global_position
			force_move(to / float(a.time), float(a.time))
			return
		"explode":
			var r := float(a.radius)
			var c: Array = a.get("color", [1.0, 0.6, 0.3])
			Effect.burst(global_position, Color(c[0], c[1], c[2]), r)
			if not p.dead and global_position.distance_to(p.global_position) <= r + p.radius:
				p.take_damage(_dmg(float(a.get("dmg", 1.0))), self)
			self_destructed = true
			die()
			return
		"cloud":
			var at := global_position if a.get("at", "") == "self" else attack_target
			var c: Array = a.get("color", [0.6, 0.9, 0.3])
			Hazard.spawn(at, float(a.radius), float(a.time), _dmg(float(a.dps)), Color(c[0], c[1], c[2]), team, self)
		"summon":
			var kinds: Array = a.kinds
			summoned = summoned.filter(func(e): return is_instance_valid(e) and not e.dead)
			var n := mini(int(a.count), int(a.get("max", 4)) - summoned.size())
			for i in n:
				summon_minion(String(kinds[i % kinds.size()]))
			Effect.ring(global_position, Color(0.7, 0.4, 1.0), 40.0, 0.5)
		"slam":
			var r := float(a.radius)
			Effect.ring(global_position, Color(0.9, 0.6, 0.4), r, 0.3)
			if not p.dead and global_position.distance_to(p.global_position) <= r + p.radius:
				p.take_damage(_dmg(float(a.get("dmg", 1.0))), self)
				_apply_effect(p, a)
		"aoe_target":
			var r := float(a.radius)
			var c: Array = a.get("color", [1.0, 0.5, 0.3])
			Effect.burst(attack_target, Color(c[0], c[1], c[2]), r)
			if not p.dead and attack_target.distance_to(p.global_position) <= r + p.radius:
				p.take_damage(_dmg(float(a.get("dmg", 1.0))), self)
				_apply_effect(p, a)
		"quills":
			var r := float(a.radius)
			Effect.ring(global_position, Color(0.85, 0.8, 0.7), r, 0.25)
			if not p.dead and global_position.distance_to(p.global_position) <= r + p.radius:
				p.take_damage(_dmg(float(a.get("dmg", 1.0))), self)
		"heal":
			if heal_target != null and is_instance_valid(heal_target) and not heal_target.dead:
				heal_target.heal(heal_target.max_hp * float(a.amount))
				Effect.ring(heal_target.global_position, Color(0.4, 1, 0.5), 22.0, 0.4)
		"howl":
			Effect.ring(global_position, Color(1, 0.4, 0.3), float(a.radius), 0.5)
			Game.float_text(global_position + Vector2(0, -40), "AWOOO!", Color(1, 0.5, 0.4))
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.dead and global_position.distance_to(e.global_position) <= float(a.radius):
					e.set_buff(1.3, 8.0)
					e.engage()
	_recover()


func _apply_effect(p: Creature, a: Dictionary) -> void:
	if p.dead:
		return
	for k in a.get("effect", {}):
		match k:
			"poison":
				p.poison(_dmg(0.25), float(a.effect[k]))
			"burn":
				p.poison(_dmg(0.3), float(a.effect[k]))
			"bleed":
				p.poison(_dmg(0.25), float(a.effect[k]))
			_:
				p.add_status(k, float(a.effect[k]))


func _shoot(a: Dictionary, dir: Vector2) -> void:
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = a.get("style", "arrow")
	pr.position = global_position + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * float(a.speed)
	pr.max_range = float(a.range)
	pr.damage = _dmg(float(a.get("dmg", 1.0)))
	pr.hit_radius = float(a.get("radius", 4.0))
	var c: Array = a.get("color", [0.9, 0.85, 0.7])
	pr.color = Color(c[0], c[1], c[2])
	pr.effect = a.get("effect", {})
	Game.world.overlay.add_child(pr)


func _land_leap(p: Creature) -> void:
	var r := float(attack.get("radius", 60.0))
	Effect.ring(global_position, Color(0.9, 0.6, 0.4), r, 0.35)
	Effect.burst(global_position, Color(0.8, 0.7, 0.6), r * 0.6)
	if not p.dead and global_position.distance_to(p.global_position) <= r + p.radius:
		p.take_damage(_dmg(float(attack.get("dmg", 1.0))), self)
		_apply_effect(p, attack)
	_recover()


func summon_minion(k: String) -> Enemy:
	var w := Game.world
	var pos := global_position
	for t in 10:
		var c := global_position + Vector2.from_angle(randf() * TAU) * randf_range(28.0, 56.0)
		if w.is_walkable_static(w.world_to_cell(c)):
			pos = c
			break
	var e := Enemy.new()
	e.kind = k
	e.level = level - 1
	e.position = pos
	e.dungeon_id = dungeon_id
	e.home = home if home != Vector2.INF else pos
	w.ysort.add_child(e)
	if dungeon_id >= 0:
		e.add_to_group("dungeon_%d" % dungeon_id)
	e.hostile = true
	e.spawned_by_monster = true
	e.engage()
	summoned.append(e)
	Effect.burst(pos, Color(0.6, 0.4, 0.9), 16.0)
	return e


func _enter_phase(k: int, ph: Dictionary) -> void:
	_phase = k + 1
	Effect.ring(global_position, Color(1, 0.3, 0.3), 70.0, 0.6)
	if ph.has("msg"):
		Game.message(String(ph.msg), Color(1, 0.45, 0.35))
		Game.float_text(global_position + Vector2(0, -60), "PHASE %d" % (_phase + 1), Color(1, 0.4, 0.3))
	if ph.has("summon"):
		for i in int(ph.summon[1]):
			summon_minion(String(ph.summon[0]))
	if ph.has("enrage"):
		set_buff(float(ph.enrage), 9999.0)
		tint = Color(1.45, 0.65, 0.6)
		sprite.modulate = tint
	if ph.has("invuln"):
		_invuln = float(ph.invuln)


func poison_immune() -> bool:
	return _trait("poison_immune") != null


func _recover() -> void:
	state = "recover"
	_state_t = float(attack.get("recover", 0.6))
	heal_target = null


func _hurt_ally(rng: float) -> Enemy:
	var best: Enemy = null
	var worst := 0.8
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead and e != self and global_position.distance_to(e.global_position) <= rng:
			var k: float = e.hp / e.max_hp
			if k < worst:
				worst = k
				best = e
	if best == null and hp / max_hp < 0.6:
		best = self
	return best


func _allies_near(r: float) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and not e.dead and global_position.distance_to(e.global_position) <= r:
			n += 1
	return n


# ---------------------------------------------------------------- traits
func _traits_tick(delta: float) -> void:
	var rg = _trait("regen")
	if rg != null and not dead and hp < max_hp:
		_regen_block -= delta
		if _regen_block <= 0.0:
			hp = minf(max_hp, hp + max_hp * float(rg) * delta)
	var en = _trait("enrage")
	if en != null and not _enraged and hp < max_hp * float(en) and not dead:
		_enraged = true
		set_buff(1.45, 9999.0)
		tint = Color(1.4, 0.6, 0.6)
		sprite.modulate = tint
		Game.float_text(global_position + Vector2(0, -44), "ENRAGED!", Color(1, 0.3, 0.2))
	var tp = _trait("teleport")
	if tp != null and _tele_cd <= 0.0 and state == "chase" and nearest_player():
		if global_position.distance_to(nearest_player().global_position) < 80.0:
			_tele_cd = float(tp)
			_teleport_away()
	if _trait("burn_day") != null and Game.daylight() > 0.35 and not Game.world.is_cave(cell()):
		Effect.burst(global_position, Color(1, 0.7, 0.3), 16.0)
		queue_free()


var _thorn_t := 0.0


func _thorns_tick(delta: float) -> void:
	## Pressed against a spiked barricade? Ouch.
	_thorn_t -= delta
	if _thorn_t > 0.0:
		return
	_thorn_t = 0.5
	var c := cell()
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var od := Defs.obj(Game.world.get_object(c + d))
		if od.has("thorns") and global_position.distance_to(Game.world.cell_pos(c + d)) < 16.0 + radius + 4.0:
			var thorn := float(od.thorns) + (Game.player.level if Game.player else 0)
			take_damage(thorn, Game.player)
			return


func _low_hp_flee() -> bool:
	var fl = _trait("flee_low")
	return fl != null and hp < max_hp * float(fl)


func _teleport_away() -> void:
	var p := nearest_player()
	for attempt in 10:
		var ang := randf() * TAU
		var to := p.global_position + Vector2(cos(ang), sin(ang)) * randf_range(130.0, 170.0)
		if Game.world.is_walkable_static(Game.world.world_to_cell(to)):
			Effect.burst(global_position, Color(1, 0.6, 1), 14.0)
			global_position = to
			stop()
			Effect.burst(to, Color(1, 0.6, 1), 14.0)
			return


func take_damage(amount: float, attacker: Creature = null, melee: bool = false) -> void:
	if dead:
		return
	if attacker != null and is_instance_valid(attacker):
		if attacker is Player:
			attacker.mark_foe(self)
		elif attacker is Ally and attacker._owner() != null:
			attacker._owner().mark_foe(self)
	if disguised:
		_wake()
	if _invuln > 0.0 and amount > 0.0:
		Game.float_text(global_position + Vector2(0, -34), "immune", Color(0.7, 0.7, 1))
		return
	# shields and armor: clubs crush through both, and a stunned or attacking guard is open
	var crush: bool = (attacker is Player and attacker.weapon_class() == "club") or has_status("sunder") or has_status("pierced")
	if has_status("sunder"):
		amount *= 1.25
	var cut := 0.0
	var sh = _trait("shielded")
	if sh != null and attacker != null and not crush and not has_status("stun") and not state in ["windup", "lunging", "recover"]:
		var from := (attacker.global_position - global_position).normalized()
		if facing.dot(from) > 0.3:
			cut = float(sh)
	var ar = _trait("armored")
	if ar != null and not crush:
		cut = maxf(cut, float(ar))
	if cut > 0.0 and amount > 0.0:
		amount *= 1.0 - cut
		if _block_msg_t <= 0.0:
			_block_msg_t = 1.2
			Game.float_text(global_position + Vector2(0, -44), "blocked" if sh != null and cut == float(sh) else "armored", Color(0.75, 0.8, 0.9))
	var who := _player_behind(attacker)
	if who != null and amount > 0.0:
		amount *= 1.0 - Monsters.level_gap(level, who.level)
	_last_attacker = attacker
	super(amount, attacker, melee)
	if dead:
		return
	var ph = _trait("phases")
	if ph != null:
		for k in ph.size():
			if not k in _phases_done and hp <= max_hp * float(ph[k].at):
				_phases_done.append(k)
				_enter_phase(k, ph[k])
	if attacker is Player and not melee and _trait("regen") != null:
		_regen_block = float(_trait("regen_block"))
		Game.float_text(global_position + Vector2(0, -44), "regeneration stopped", Color(0.8, 0.9, 1))
	var q = _trait("quills")
	if q != null and melee and _quill_cd <= 0.0:
		_quill_cd = float(q.cd)
		var a := {"type": "quills", "windup": 0.3, "recover": 0.4, "radius": float(q.radius), "dmg": float(q.dmg)}
		_start_windup(a, attacker if attacker else nearest_player())
		return
	if def.temper == "passive":
		_flee(3.0)
	elif _low_hp_flee():
		_flee(4.0)
	else:
		engage()
	alert_group()


func die() -> void:
	super()
	if is_instance_valid(_last_attacker) and _last_attacker is Player:
		var xp := Monsters.xp_for(def, level, _last_attacker.level)
		if spawned_by_monster:
			xp = maxi(1, roundi(xp * SPAWNED_XP))
		_last_attacker.on_kill(self, xp)
	elif is_instance_valid(_last_attacker) and _last_attacker is Ally:   # killed by a summon: its master gets the kill effects
		var op: Player = _last_attacker._owner()
		if op != null and op.kit != null:
			op.kit.on_kill(self)
	var by_player := is_instance_valid(_last_attacker) and _last_attacker is Player
	var drops: Array = def.get("drops", [])
	var luck := 1.5 if by_player and _last_attacker.has_charm("luck") else 1.0
	for dr in drops:
		if self_destructed and dr[0] == "volatile_charge":   # it blew itself up: kill a Bomb Bot first for its charge
			continue
		var chance: float = dr[3] * (luck if float(dr[3]) <= 0.2 else 1.0)
		if randf() <= chance:
			var n := randi_range(dr[1], dr[2])
			if n > 0:
				Game.world.spawn_drop(cell(), dr[0], n)
				if by_player and float(dr[3]) <= 0.2:
					Game.message("Rare drop: %s!" % Items.name_of(dr[0]), Color(1, 0.75, 0.3))
	if kind == "zombie" and randf() < 0.45:  # zombies carry all sorts of junk
		var total := 0.0
		for j in Monsters.ZOMBIE_JUNK:
			total += float(j[3])
		var r := randf() * total
		for j in Monsters.ZOMBIE_JUNK:
			r -= float(j[3])
			if r <= 0.0:
				Game.world.spawn_drop(cell(), j[0], randi_range(j[1], j[2]))
				if float(j[3]) < 1.0 and by_player:
					Game.message("Rare drop: %s!" % Items.name_of(j[0]), Color(1, 0.75, 0.3))
				break
	if _trait("boss") != null:
		var overworld: bool = _trait("champion") != null or _trait("epic") != null
		var g := Game.world.roll_world_gear(level) if overworld else Dungeons.uncommon_gear()
		if g != "":
			Game.world.spawn_drop(cell(), g, 1)
			Game.message("%s dropped %s!" % [def.name, Items.name_of(g)], Color(0.6, 1, 0.6))
	if _trait("unseals") != null:
		Game.world.unseal_near(cell(), 22)
	if _trait("epic") != null and by_player:
		Game.message("%s has fallen!" % def.name, Color(1, 0.85, 0.3))
	var bdrops: Array = def.get("boss_drops", [])
	if not bdrops.is_empty():
		var is_mini: bool = _trait("boss") == "mini"
		if not is_mini or randf() < 0.75:
			var pick: String = bdrops[randi() % bdrops.size()]
			Game.world.spawn_drop(cell(), pick, 1)
			Game.message("%s dropped %s!" % [def.name, Items.name_of(pick)], Color(1, 0.6, 1))
			if not is_mini and bdrops.size() > 1 and randf() < 0.3:
				var second: String = bdrops[(bdrops.find(pick) + 1) % bdrops.size()]
				Game.world.spawn_drop(cell(), second, 1)
				Game.message("...and %s!" % Items.name_of(second), Color(1, 0.6, 1))
	var lr = _trait("loot_roll")
	if lr != null:
		for g in Dungeons.roll_chest(String(lr)):
			Game.world.spawn_drop(cell(), g[0], g[1])
	if elite:   # sci-fi elites drop sci-fi parts and often gear (medieval chest loot made no sense there)
		for g in (Game.world.roll_scifi_drop(level) if Game.world.kind == "scifi" else Dungeons.roll_chest("normal")):
			Game.world.spawn_drop(cell(), g[0], g[1])
			if Game.world.kind == "scifi" and Items.get_def(String(g[0])).has("class"):
				Game.message("%s dropped %s!" % [display_name, Items.name_of(g[0])], Color(0.6, 1, 0.6))
	if carries_key:
		Game.world.spawn_drop(cell(), "dungeon_key", 1)
	if _poison_t > 0.0 and _killer() and _killer().has_milestone("contagion"):
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != self and not e.dead and e.global_position.distance_to(global_position) < 80.0:
				e.poison(_poison_dps, 4.0)
		Effect.ring(global_position, Color(0.6, 0.9, 0.3), 80.0, 0.4)
	var dc = _trait("death_cloud")
	if dc != null:
		Hazard.spawn(global_position, float(dc.radius), float(dc.time), Monsters.dmg_at(def, level) * float(dc.dps), Color(0.6, 0.9, 0.3), team, null)
	if dungeon_id >= 0 and Game.dungeons:
		Game.dungeons.on_enemy_died(self)
	var sp = _trait("split")
	if sp != null:
		for i in int(sp[1]):
			var e := Spawner.spawn(sp[0], global_position + Vector2(randf_range(-14, 14), randf_range(-14, 14)), maxi(1, level - 3))
			if dungeon_id >= 0:
				e.dungeon_id = dungeon_id
				e.home = global_position
				e.add_to_group("dungeon_%d" % dungeon_id)
			e.tint = tint
			e.hostile = true
			e.spawned_by_monster = true
			e.state = "chase"
	Effect.burst(global_position, Color(0.8, 0.8, 0.8), 14.0)
	queue_free()


# ================================================================ warning shapes
class AttackIndicator extends Node2D:
	var enemy: Enemy

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if enemy.state != "windup" or enemy.attack.is_empty():
			return
		var a: Dictionary = enemy.attack
		var k := clampf(1.0 - enemy._state_t / float(a.windup), 0.0, 1.0)
		var dir := enemy.attack_dir
		var red := Color(1, 0.15, 0.1)
		match a.type:
			"lunge", "charge":
				_lane(dir, float(a.speed) * float(a.time) + 10.0, enemy.radius * 2.0, k, red)
			"shoot":
				_lane(dir, float(a.range), 8.0, k, red)
			"spray":
				var cnt := int(a.count)
				var spread := deg_to_rad(float(a.get("spread", 360.0)))
				for i in cnt:
					var ang: float = dir.angle() + TAU * i / cnt if spread >= TAU - 0.01 else dir.angle() - spread * 0.5 + spread * (float(i) / maxf(1.0, cnt - 1.0))
					var dv := Vector2.from_angle(ang)
					draw_line(dv * 10.0, dv * float(a.range) * maxf(k, 0.15), Color(red, 0.55), 2.0)
			"leap":
				_circle(enemy.attack_target - enemy.global_position, float(a.radius), k, red)
			"explode":
				_circle(Vector2.ZERO, float(a.radius), k, Color(0.6, 0.9, 1.0))
			"cloud":
				var c2: Array = a.get("color", [0.6, 0.9, 0.3])
				var at2: Vector2 = Vector2.ZERO if a.get("at", "") == "self" else enemy.attack_target - enemy.global_position
				_circle(at2, float(a.radius), k, Color(c2[0], c2[1], c2[2]))
			"summon":
				draw_arc(Vector2.ZERO, 30.0 + 20.0 * k, 0, TAU, 32, Color(0.7, 0.4, 1.0, 0.7), 2.0)
			"bite":
				var reach := float(a.reach)
				var half := deg_to_rad(float(a.cone))
				var pts := PackedVector2Array([Vector2.ZERO])
				var fill := PackedVector2Array([Vector2.ZERO])
				for i in 13:
					var ang := dir.angle() - half + 2.0 * half * i / 12.0
					pts.append(Vector2(cos(ang), sin(ang)) * reach)
					fill.append(Vector2(cos(ang), sin(ang)) * reach * maxf(k, 0.05))
				draw_colored_polygon(pts, Color(red, 0.15))
				draw_colored_polygon(fill, Color(red, 0.3))
				pts.append(Vector2.ZERO)
				draw_polyline(pts, Color(red, 0.85), 1.5)
			"slam", "quills":
				_circle(Vector2.ZERO, float(a.radius), k, red)
			"aoe_target":
				var c: Array = a.get("color", [1, 0.3, 0.2])
				_circle(enemy.attack_target - enemy.global_position, float(a.radius), k, Color(c[0], c[1], c[2]))
			"heal":
				if enemy.heal_target != null and is_instance_valid(enemy.heal_target):
					_circle(enemy.heal_target.global_position - enemy.global_position, 18.0, k, Color(0.3, 1, 0.4))
			"howl":
				draw_arc(Vector2.ZERO, float(a.radius) * k, 0, TAU, 48, Color(1, 0.4, 0.3, 0.6), 2.0)

	func _lane(dir: Vector2, len: float, w: float, k: float, red: Color) -> void:
		var n := dir.orthogonal() * w * 0.5
		var full := PackedVector2Array([n, n + dir * len, -n + dir * len, -n])
		var part := PackedVector2Array([n, n + dir * len * maxf(k, 0.02), -n + dir * len * maxf(k, 0.02), -n])
		draw_colored_polygon(full, Color(red, 0.15))
		draw_colored_polygon(part, Color(red, 0.3))
		full.append(n)
		draw_polyline(full, Color(red, 0.8), 1.5)

	func _circle(at: Vector2, r: float, k: float, col: Color) -> void:
		draw_set_transform(at, 0, Vector2(1, 0.75))
		draw_circle(Vector2.ZERO, r, Color(col, 0.15))
		draw_circle(Vector2.ZERO, r * maxf(k, 0.02), Color(col, 0.28))
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(col, 0.9), 2.0)
		draw_set_transform(Vector2.ZERO)
