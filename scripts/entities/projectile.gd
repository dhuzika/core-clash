class_name Projectile
extends Node2D
## A skillshot: flies straight, hits the first creature of the other team,
## stops at walls / trees / mountains. Drawn in code, no art needed.

var team := "player"
var vel := Vector2.ZERO
var max_range := 300.0
var damage := 10.0
var hit_radius := 6.0
var color := Color(0.5, 0.8, 1.0)
var style := "orb"   # orb | arrow | rock | web | fire
var effect: Dictionary = {}   # e.g. {"slow": 2.0} applied on hit
var owner_creature: Creature
var boomerang := false
var weapon_class := ""
var poison := false
# Will-o'-Wisp: a fairy sparkle blinds 25% of the time. A blind player can't use skills and misses
# half their attacks, so it's short on players.
const WISP_CHANCE := 0.25
const WISP_BLIND_PLAYER := 1.0
const WISP_BLIND_MONSTER := 2.0
var source_name := ""    # the skill it belongs to (arena report)
var skill_shot := false  # a player's skill (thrown axe / javelin / knife): PvP skill factor on players
var pierce := false      # keeps flying through creatures (ballista bolts)
var over_walls := false  # flies over player-built walls (towers)
var on_hit: Callable     # if set, called with the creature instead of the normal damage
var on_impact: Callable  # called where it lands (wall or end of range)
var shot: Dictionary = {}   # archer skill data: Skills.shot_hit / shot_impact handle the effect
var shot_bounces := 0
var shot_skip: Array = []
var _returning := false
var _had_owner := false   # shot by someone: if they're deleted mid-flight, their hit code can't run
var _hit_list: Array = []

var _travelled := 0.0
var _trail: Array[Vector2] = []


func _ready() -> void:
	z_index = 20
	_had_owner = owner_creature != null


func _physics_process(delta: float) -> void:
	var tk := MageKit.time_factor(position, team)   # time bubble / time stop
	if tk <= 0.0:
		return
	var step := vel * delta * tk
	position += step
	_travelled += step.length()
	_trail.push_front(position)
	if _trail.size() > 6:
		_trail.pop_back()
	var pc := Game.world.world_to_cell(position)
	if Game.world.is_blocked_point(position) and not Defs.ground(Game.world.get_ground(pc)).get("low", false) \
			and not (over_walls and Defs.ground(Game.world.get_ground(pc)).walk and Defs.obj(Game.world.get_object(pc)).has("build")):
		if boomerang and not _returning:
			_turn_back()
		else:
			_impact()
		return
	for cr in get_tree().get_nodes_in_group("creatures"):
		if cr.dead or cr.team == team or cr.disguised:
			continue
		if cr in _hit_list:
			continue
		if position.distance_to(cr.global_position + Vector2(0, -8)) <= hit_radius + cr.radius:
			# shields: block or bounce projectiles coming from the front
			if cr is Player and (cr.stances.has("block") or cr.stances.has("shield_wall") or cr.stances.has("reflect")):
				var from_dir := -vel.normalized()
				if absf(rad_to_deg(cr.facing.angle_to(from_dir))) <= 75.0:
					if cr.stances.has("reflect"):
						team = cr.team
						owner_creature = cr
						vel = -vel
						_travelled = 0.0
						Game.float_text(cr.global_position + Vector2(0, -40), "Reflected!", Color(0.6, 0.8, 1))
					else:
						Game.float_text(cr.global_position + Vector2(0, -30), "blocked", Color(0.6, 0.8, 1))
						cr.gain_weapon_xp("shield", damage)
						_impact()
					return
			if cr is Player and cr.dodge_projectile():
				_hit_list.append(cr)
				Game.float_text(cr.global_position + Vector2(0, -40), "blown aside", Color(0.8, 1, 0.9))
				continue
			if not shot.is_empty() or on_hit.is_valid():
				if _had_owner and not is_instance_valid(owner_creature):
					queue_free()   # its shooter is gone (left the game, arena round over): the hit code went with it
					return
				if not shot.is_empty():
					Skills.shot_hit(self, cr)
				else:
					on_hit.call(cr)
				if pierce or boomerang:
					_hit_list.append(cr)
					continue
				_hit_list.append(cr)
				queue_free()
				return
			var dmg := damage
			if skill_shot and cr is Player and cr != owner_creature:
				dmg = Skills.pvp_skill_damage(dmg, weapon_class)
			var prev := CombatLog.push(source_name if source_name != "" else CombatLog.source, owner_creature as Player if is_instance_valid(owner_creature) else null)
			cr.take_damage(dmg, owner_creature if is_instance_valid(owner_creature) else null)   # the shooter may have died since
			if is_instance_valid(owner_creature) and owner_creature is Player:
				owner_creature.on_dealt_damage(cr, damage, weapon_class)
			if poison and not cr.dead:
				cr.poison(3.0 + (owner_creature.level if is_instance_valid(owner_creature) else 1) * 0.4, 4.0)
			for k in effect:
				if k == "wisp":   # Will-o'-Wisp (Sylph fairies): sometimes blinds
					if randf() < WISP_CHANCE:
						cr.add_status("blind", WISP_BLIND_PLAYER if cr is Player else WISP_BLIND_MONSTER)
				else:
					cr.add_status(k, float(effect[k]))
			CombatLog.pop(prev)
			if boomerang or pierce:
				_hit_list.append(cr)
				continue
			_impact()
			return
	if _returning and owner_creature != null and is_instance_valid(owner_creature):
		var back := owner_creature.global_position + Vector2(0, -8) - position
		vel = back.normalized() * vel.length()
		if back.length() < 16.0:
			queue_free()
		queue_redraw()
		return
	if _travelled >= max_range:
		if boomerang and not _returning:
			_turn_back()
		else:
			_land()
			queue_free()
	queue_redraw()


func _turn_back() -> void:
	_returning = true
	_hit_list.clear()


func _land() -> void:
	if not shot.is_empty():
		Skills.shot_impact(self, position)
	elif on_impact.is_valid() and (not _had_owner or is_instance_valid(owner_creature)):
		on_impact.call(position)


func _impact() -> void:
	_land()
	Effect.burst(position, color, hit_radius * 3.0)
	queue_free()


func _draw() -> void:
	if style == "arrow":
		var d := vel.normalized()
		draw_line(-d * 12.0, Vector2.ZERO, Color(0.55, 0.4, 0.25), 2.0)
		draw_line(Vector2.ZERO, -d * 3.0 + d.orthogonal() * 3.0, Color(0.85, 0.85, 0.9), 2.0)
		draw_line(Vector2.ZERO, -d * 3.0 - d.orthogonal() * 3.0, Color(0.85, 0.85, 0.9), 2.0)
		return
	if style == "rock":
		draw_circle(Vector2.ZERO, hit_radius, color)
		draw_circle(Vector2(-1, -1), hit_radius * 0.5, color.lightened(0.3))
		return
	if style == "web":
		draw_circle(Vector2.ZERO, hit_radius, Color(1, 1, 1, 0.35))
		for k in 6:
			var a := k * TAU / 6.0
			draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * hit_radius * 1.3, Color(0.95, 0.95, 1, 0.9), 1.0)
		draw_arc(Vector2.ZERO, hit_radius * 0.7, 0, TAU, 12, Color(0.95, 0.95, 1, 0.9), 1.0)
		return
	for i in _trail.size():
		var a := 0.5 * (1.0 - float(i) / _trail.size())
		draw_circle(_trail[i] - position, hit_radius * (1.0 - i * 0.12), Color(color, a))
	draw_circle(Vector2.ZERO, hit_radius + 2.0, Color(color, 0.5))
	draw_circle(Vector2.ZERO, hit_radius * 0.6, Color(1, 1, 1, 0.95))
