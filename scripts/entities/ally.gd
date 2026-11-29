class_name Ally
extends Creature
## Constellation Knight star-forms: they fight on your side.
##   hunter  shoots star bolts from range
##   bear    tanky, draws nearby enemies onto itself (taunt)
##   serpent bites poison and sometimes root

const KINDS := {
	"hunter": {"name": "Star Hunter", "sheet": "skeleton_archer", "hp": 0.5, "dmg": 0.6, "speed": 130.0, "scale": 1.0, "range": 170.0},
	"bear": {"name": "Star Bear", "sheet": "black_bear", "hp": 1.4, "dmg": 0.7, "speed": 115.0, "scale": 1.3, "range": 0.0, "taunt": true},
	"serpent": {"name": "Star Serpent", "sheet": "salamander", "hp": 0.7, "dmg": 0.5, "speed": 140.0, "scale": 1.25, "range": 0.0},
	# archer
	"fairy": {"name": "Fairy", "sheet": "fairy", "hp": 0.35, "dmg": 0.4, "speed": 150.0, "scale": 0.9, "range": 170.0, "heal": true, "tint": [1.2, 1.0, 1.3]},
	"fairy2": {"name": "Fairy", "sheet": "fairy", "hp": 0.35, "dmg": 0.4, "speed": 150.0, "scale": 0.9, "range": 170.0, "heal": true, "tint": [1.0, 1.25, 1.2]},
	"decoy": {"name": "Decoy", "sheet": "", "hp": 0.4, "dmg": 0.0, "speed": 0.0, "scale": 1.0, "range": 0.0, "taunt": true, "idle": true, "tint": [0.8, 0.7, 1.1]},
	"titan": {"name": "Phantom Titan", "sheet": "phantom_titan", "hp": 6.0, "dmg": 3.0, "speed": 120.0, "scale": 3.0, "range": 0.0, "taunt": true,
		"aoe": 80.0, "hunt": 520.0, "tint": [1.0, 1.0, 1.0]},
}

var kind := "hunter"
var life := 20.0
var permanent := false
var owner_player: Player = null   # who summoned us (defaults to the local player)
var on_expire: Callable   # called with our position when we run out of time or die
var taunt := false
var _def: Dictionary
var _cd := 0.0
var _foe: Creature = null
var _think := 0.0


func _ready() -> void:
	_def = KINDS[kind]
	var p := _owner()
	team = p.team
	display_name = _def.name
	taunt = _def.get("taunt", false)
	max_hp = roundf(p.max_hp * float(_def.hp) * (1.0 + p.order_minor("summon_hp")) * (2.0 if p.has_milestone("zodiac") else 1.0))
	hp = max_hp
	speed = float(_def.speed)
	tint = Color(0.65, 0.8, 1.9)
	if _def.has("tint"):
		tint = Color(_def.tint[0], _def.tint[1], _def.tint[2], 0.85 if kind == "titan" else 1.0)
	var sheet: String = _def.sheet
	if sheet == "":   # decoys look like you
		sheet = p.sprite.texture.resource_path.get_file().get_basename()
	radius = 24.0 if kind == "titan" else 9.0
	_setup_body("res://assets/creatures/%s.png" % sheet, 16, float(_def.scale))
	add_to_group("allies")
	var l := PointLight2D.new()
	l.texture = Game.light_texture()
	l.texture_scale = 0.45
	l.color = Color(0.6, 0.75, 1.0)
	l.energy = 0.7
	add_child(l)
	Effect.burst(global_position, Color(0.7, 0.8, 1.0), 24.0)


func damage() -> float:
	var p := _owner()
	var d := p.attack_damage() * float(_def.dmg) * (1.0 + p.order_minor("summon_dmg"))
	if p.has_milestone("celestial_guidance"):
		d *= 1.3
	if p.has_milestone("night_sky") and Game.is_night():
		d *= 1.5
	if p._hunt_t > 0.0:
		d *= 2.0
	return d


func _after_physics(delta: float) -> void:
	var p := _owner()
	if p == null or p.dead:
		return
	if not permanent:
		life -= delta
		if life <= 0.0:
			Effect.burst(global_position, Color(0.7, 0.8, 1.0), 18.0)
			if on_expire.is_valid():
				on_expire.call(global_position)
			queue_free()
			return
	_cd -= delta * (1.5 if p._hunt_t > 0.0 else 1.0)
	_think -= delta
	if p.has_milestone("celestial_guidance") and global_position.distance_to(p.global_position) < 90.0 and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.02 * delta)
	if _def.get("idle", false):
		return
	if _def.get("heal", false) and p._since_combat > 4.0:
		p.heal_quiet(p.max_hp * 0.015 * delta)
	if _think <= 0.0:
		_think = 0.3
		_foe = null
		var bd := float(_def.get("hunt", 280.0))
		for e in Skills._enemies(team):   # monsters, and in a 1v1 the other player and their allies
			if e is Enemy and e.def.get("temper", "") == "passive":
				continue
			var d: float = e.global_position.distance_to(p.global_position if not _def.has("hunt") else global_position)
			if d < bd:
				bd = d
				_foe = e
	if _foe != null and is_instance_valid(_foe) and not _foe.dead:
		var to: float = global_position.distance_to(_foe.global_position)
		face_toward(_foe.global_position)
		if float(_def.range) > 0.0:
			if to > float(_def.range):
				if not is_moving():
					move_to(_foe.global_position)
			else:
				stop()
				if _cd <= 0.0:
					_cd = 1.2
					var pr := Projectile.new()
					pr.team = team
					pr.owner_creature = self
					pr.style = "orb"
					pr.color = Color(0.7, 0.85, 1.0)
					var dir := (_foe.global_position - global_position).normalized()
					pr.position = global_position + Vector2(0, -8) + dir * 10.0
					pr.vel = dir * 420.0
					pr.max_range = 260.0
					pr.damage = damage()
					pr.hit_radius = 5.0
					if _def.get("heal", false) and p.has_milestone("will_o_wisp"):
						pr.effect = {"blind": 2.0}
					Game.world.overlay.add_child(pr)
		else:
			if in_reach(_foe, 20.0):
				stop()
				if _cd <= 0.0 and _def.has("aoe"):
					_cd = 1.5
					Effect.ring(global_position, Color(0.8, 0.6, 1.0), float(_def.aoe), 0.35)
					Effect.burst(global_position, Color(0.7, 0.5, 1.0), float(_def.aoe) * 0.6)
					for e in Skills.in_circle(global_position, float(_def.aoe), team):
						e.take_damage(damage(), self)
						if is_instance_valid(e) and not e.dead:
							e.add_status("stun", 0.5)
				elif _cd <= 0.0:
					_cd = 1.0
					_foe.take_damage(damage(), self)
					Effect.burst(_foe.global_position + Vector2(0, -8), Color(0.7, 0.85, 1.0), 10.0)
					if kind == "serpent" and is_instance_valid(_foe) and not _foe.dead:
						_foe.poison(damage() * 0.3, 4.0)
						if randf() < (0.6 if p.has_milestone("gravity_well") else 0.3):
							_foe.add_status("root", 1.0)
			elif not is_moving() or randf() < 0.1:
				move_to(_foe.global_position)
	else:
		# follow the knight
		if global_position.distance_to(p.global_position) > 70.0 and (not is_moving() or randf() < 0.05):
			move_to(p.global_position + Vector2.from_angle(randf() * TAU) * 40.0)


func take_damage(amount: float, attacker: Creature = null, melee: bool = false) -> void:
	var p := _owner()
	if p and p.has_milestone("zodiac") and amount > 0.0:
		amount = maxf(1.0, amount - p.defense() * 0.3)  # shares some of the knight's armor
	super(amount, attacker, melee)


func die() -> void:
	super()
	if on_expire.is_valid():
		on_expire.call_deferred(global_position)
	Effect.burst(global_position, Color(0.7, 0.8, 1.0), 20.0)
	queue_free()


func _owner() -> Player:
	return owner_player if owner_player != null and is_instance_valid(owner_player) else Game.player
