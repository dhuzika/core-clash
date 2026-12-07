class_name Ally
extends Creature
## Constellation Knight star-forms: they fight on your side.
##   hunter  shoots star bolts from range      special: Starfall Volley (fan of 5 piercing star arrows)
##   bear    tanky, draws enemies onto itself  special: Starquake Maul (leap + stunning slam)
##   serpent bites poison and sometimes root   special: Venom Spit (roots, leaves a poison cloud)
## Specials fire on their own when a foe is in range; Call the Hunt makes them recharge twice as fast.
## Summons only fight what you're fighting: something you hit, that hit you, or that hit one of them
## (Player.is_foe, 10 seconds after the last blow). The Phantom Titan ("hunt") hunts on its own.

const KINDS := {
	"hunter": {"name": "Star Hunter", "sheet": "skeleton_archer", "hp": 0.5, "dmg": 0.6, "speed": 130.0, "scale": 1.0, "range": 170.0,
		"special": {"name": "Starfall Volley", "cd": 8.0, "range": 260.0}},
	"bear": {"name": "Star Bear", "sheet": "black_bear", "hp": 1.4, "dmg": 0.7, "speed": 115.0, "scale": 1.3, "range": 0.0, "taunt": true,
		"special": {"name": "Starquake Maul", "cd": 9.0, "range": 140.0}},
	"serpent": {"name": "Star Serpent", "sheet": "salamander", "hp": 0.7, "dmg": 0.5, "speed": 140.0, "scale": 1.25, "range": 0.0,
		"special": {"name": "Venom Spit", "cd": 7.0, "range": 210.0}},
	# archer
	"fairy": {"name": "Fairy", "sheet": "fairy", "hp": 0.35, "dmg": 0.65, "speed": 220.0, "scale": 0.9, "range": 240.0, "heal": true, "fly": true, "orbit": 0.0, "tint": [1.2, 1.0, 1.3]},
	"fairy2": {"name": "Fairy", "sheet": "fairy", "hp": 0.35, "dmg": 0.65, "speed": 220.0, "scale": 0.9, "range": 240.0, "heal": true, "fly": true, "orbit": PI, "tint": [1.0, 1.25, 1.2]},
	"decoy": {"name": "Decoy", "sheet": "", "hp": 0.4, "dmg": 0.0, "speed": 0.0, "scale": 1.0, "range": 0.0, "taunt": true, "idle": true, "tint": [0.8, 0.7, 1.1]},
	# mercenaries (hired with contracts; in a 1v1 they come with the attacker)
	"merc_brute": {"name": "Goblin Brute", "sheet": "goblin_brute", "hp": 1.3, "dmg": 0.8, "speed": 115.0, "scale": 1.35, "range": 0.0, "tint": [1.0, 0.95, 0.85]},
	"merc_archer": {"name": "Bandit Archer", "sheet": "bandit_archer", "hp": 0.6, "dmg": 0.6, "speed": 120.0, "scale": 1.0, "range": 210.0, "tint": [1.0, 1.0, 1.0]},
	"merc_sapper": {"name": "Goblin Sapper", "sheet": "goblin", "hp": 0.6, "dmg": 0.5, "speed": 125.0, "scale": 0.85, "range": 0.0, "sapper": true, "tint": [1.25, 0.85, 0.6]},
	"titan": {"name": "Phantom Titan", "sheet": "phantom_titan", "hp": 6.0, "dmg": 3.0, "speed": 120.0, "scale": 3.0, "range": 0.0, "taunt": true,
		"aoe": 80.0, "hunt": 520.0, "tint": [1.0, 1.0, 1.0]},
}

var kind := "hunter"
var custom_def: Dictionary = {}   # undead: built from the monster that was raised
var life := 20.0
var permanent := false
var owner_player: Player = null   # who summoned us (defaults to the local player)
var on_expire: Callable   # called with our position when we run out of time or die
var taunt := false
var _def: Dictionary
var _cd := 0.0
var _foe: Creature = null
var _think := 0.0
var special_cd := 3.0        # first special a few seconds after appearing
var _fly_t := 0.0
var _pulse_t := 2.0
var _casting := 0.0           # wind-up of a special (stands still)


func _ready() -> void:
	_def = custom_def if not custom_def.is_empty() else KINDS[kind]
	var p := _owner()
	team = p.team
	display_name = _def.name
	taunt = _def.get("taunt", false)
	if _def.has("hp_abs"):
		max_hp = roundf(float(_def.hp_abs) * (1.0 + p.order_minor("summon_hp")) * (2.0 if p.has_milestone("undying_horde") else 1.0))
	else:
		max_hp = roundf(p.max_hp * float(_def.hp) * (1.0 + p.order_minor("summon_hp")) * (2.0 if p.has_milestone("zodiac") else 1.0))
	hp = max_hp
	speed = float(_def.speed)
	tint = Color(0.65, 0.8, 1.9)
	if _def.has("tint"):
		tint = Color(_def.tint[0], _def.tint[1], _def.tint[2], 0.85 if kind == "titan" else 1.0)
	var sheet: String = _def.sheet
	if sheet == "":   # decoys look like you
		sheet = p.sprite.texture.resource_path.get_file().get_basename()
	radius = 24.0 if kind == "titan" else float(_def.get("radius", 9.0))
	_setup_body("res://assets/creatures/%s.png" % sheet, 16, float(_def.scale))
	add_to_group("allies")
	var l := PointLight2D.new()
	l.texture = Game.light_texture()
	l.texture_scale = 0.45
	l.color = Color(0.5, 1.0, 0.6) if _def.get("undead", false) else Color(0.6, 0.75, 1.0)
	l.energy = 0.7
	add_child(l)
	Effect.burst(global_position, Color(0.7, 0.8, 1.0), 24.0)
	if _def.get("undead", false):
		add_to_group("undead_minions")


func damage() -> float:
	var p := _owner()
	var km: float = p.kit.summon_mult() if p.kit != null else 1.0
	if _def.has("dmg_abs"):   # undead hit like the monster they were
		return float(_def.dmg_abs) * (1.0 + p.order_minor("summon_dmg")) * (1.3 if p.has_milestone("dark_pact") else 1.0) * km
	var d := p.attack_damage() * float(_def.dmg) * (1.0 + p.order_minor("summon_dmg")) * km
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
	if (permanent or _def.get("undead", false)) and global_position.distance_to(p.global_position) > 600.0:
		# left behind (e.g. you went into a dungeon or a cave, which can't be walked to): catch up
		global_position = p.global_position + Vector2.from_angle(randf() * TAU) * 40.0
		stop()
		_foe = null
		Effect.burst(global_position, Color(0.85, 0.9, 1.0), 16.0)
	if _def.get("fly", false):
		_fairy_tick(p, delta)
		return
	if _def.get("sapper", false) and _sapper_tick(p, delta):
		return
	if _def.get("undead", false):
		if p.has_milestone("undying_horde") and hp < max_hp:
			hp = minf(max_hp, hp + max_hp * 0.02 * delta)
	if _def.get("heal", false) and p._since_combat > 4.0:
		p.heal_quiet(p.max_hp * 0.015 * delta)
	if _think <= 0.0:
		_think = 0.3
		_foe = null
		var bd := float(_def.get("hunt", 280.0))
		for e in Skills._enemies(team):   # monsters, and in a 1v1 the other player and their allies
			if e is Enemy and e.def.get("temper", "") == "passive":
				continue
			if not _def.has("hunt") and not p.is_foe(e):   # only what you're fighting (the titan hunts on its own)
				continue
			var d: float = e.global_position.distance_to(p.global_position if not _def.has("hunt") else global_position)
			if d < bd:
				bd = d
				_foe = e
	special_cd -= delta * (2.0 if p._hunt_t > 0.0 else 1.0)
	if _casting > 0.0:
		_casting -= delta
		return
	if _foe != null and is_instance_valid(_foe) and not _foe.dead and _def.has("special") and special_cd <= 0.0 \
			and global_position.distance_to(_foe.global_position) <= float(_def.special.range):
		_start_special(_foe)
		return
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
						pr.effect = {"wisp": 1.0}
					if _def.get("undead", false):
						pr.color = Color(0.5, 1.0, 0.6)
						if p.has_milestone("grave_chill"):
							pr.effect = {"slow": 1.0}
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
					if _def.get("undead", false) and p.has_milestone("grave_chill") and is_instance_valid(_foe) and not _foe.dead:
						_foe.add_status("slow", 1.0)
					if kind == "serpent" and is_instance_valid(_foe) and not _foe.dead:
						_foe.poison(damage() * 0.3, 4.0)
						if randf() < (0.6 if p.has_milestone("gravity_well") else 0.3):
							_foe.add_status("root", 1.0)
			elif _def.has("leap") and _cd <= 0.0 and to <= float(_def.leap):
				_leap_smash(_foe)
			elif not is_moving() or randf() < 0.1:
				move_to(_foe.global_position)
	else:
		# follow the knight
		if global_position.distance_to(p.global_position) > 70.0 and (not is_moving() or randf() < 0.05):
			move_to(p.global_position + Vector2.from_angle(randf() * TAU) * 40.0)


func take_damage(amount: float, attacker: Creature = null, melee: bool = false) -> void:
	var p := _owner()
	if p != null and attacker != null and is_instance_valid(attacker) and not dead:
		p.mark_foe(attacker)
		if attacker is Player:
			attacker.mark_foe(self)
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


# ================================================================ special attacks
func _start_special(foe: Creature) -> void:
	special_cd = float(_def.special.cd)
	stop()
	face_toward(foe.global_position)
	Game.float_text(global_position + Vector2(0, -44), String(_def.special.name), Color(0.75, 0.85, 1.0))
	var col := Color(0.7, 0.8, 1.0)
	match kind:
		"hunter":
			_casting = 0.45
			var dir := (foe.global_position - global_position).normalized()
			for k in 5:
				Effect.lane(global_position, dir.rotated(deg_to_rad(-20.0 + 10.0 * k)), 260.0, 4.0, Color(col, 0.6))
			get_tree().create_timer(0.45).timeout.connect(_volley.bind(dir))
		"bear":
			_casting = 0.75
			var at := foe.global_position
			Effect.telegraph(at, col, 72.0, 0.7)
			collision_mask = 0
			force_move((at - global_position) / 0.35, 0.35)
			get_tree().create_timer(0.7).timeout.connect(_maul.bind(at))
		"serpent":
			_casting = 0.3
			var dir := (foe.global_position - global_position).normalized()
			Effect.lane(global_position, dir, 210.0, 6.0, Color(0.55, 0.9, 0.3, 0.6))
			get_tree().create_timer(0.3).timeout.connect(_spit.bind(foe))


func _leap_smash(foe: Creature) -> void:
	## Battle Robot: leaps next to its target and smashes it (like the robot machine weapon).
	_cd = 1.0
	var dir := (foe.global_position - global_position).normalized()
	var land: Vector2 = foe.global_position - dir * (foe.radius + 14.0)
	if Game.world.is_walkable_static(Game.world.world_to_cell(land)):
		global_position = land
	stop()
	Effect.burst(foe.global_position, Color(0.95, 0.8, 0.3), 18.0)
	foe.take_damage(damage() * 1.3, self)


func _volley(dir: Vector2) -> void:
	if dead:
		return
	for k in 5:
		var d := dir.rotated(deg_to_rad(-20.0 + 10.0 * k))
		var pr := Projectile.new()
		pr.team = team
		pr.owner_creature = self
		pr.style = "orb"
		pr.color = Color(0.8, 0.9, 1.0)
		pr.position = global_position + Vector2(0, -8) + d * 10.0
		pr.vel = d * 480.0
		pr.max_range = 280.0
		pr.damage = damage() * 1.2
		pr.hit_radius = 5.0
		pr.pierce = true
		Game.world.overlay.add_child(pr)


func _maul(at: Vector2) -> void:
	if dead:
		return
	collision_mask = 1
	Effect.ring(global_position, Color(0.75, 0.85, 1.0), 72.0, 0.4)
	Effect.burst(global_position, Color(0.85, 0.9, 1.0), 50.0)
	for e in Skills.in_circle(global_position, 72.0, team):
		e.take_damage(damage() * 2.5, self)
		if is_instance_valid(e) and not e.dead:
			e.add_status("stun", 1.2)
			if e is Enemy and e.state != "sleep":
				e._last_attacker = self   # roar: it turns on the bear


func _spit(foe) -> void:   # untyped: the target may be gone when the timer fires
	if dead:
		return
	var aim: Vector2 = foe.global_position if is_instance_valid(foe) else global_position + facing * 100.0
	var dir := (aim - global_position).normalized()
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = "orb"
	pr.color = Color(0.55, 0.95, 0.3)
	pr.position = global_position + Vector2(0, -8) + dir * 10.0
	pr.vel = dir * 380.0
	pr.max_range = 240.0
	pr.damage = damage() * 1.3
	pr.hit_radius = 7.0
	pr.effect = {"root": 1.5}
	var me := self
	var cloud_dps := damage() * 0.6
	var t := team
	pr.on_impact = func(pos: Vector2):
		Hazard.spawn(pos, 56.0, 4.0, cloud_dps, Color(0.55, 0.9, 0.3), t, me if is_instance_valid(me) else null)
	Game.world.overlay.add_child(pr)


# ================================================================ fairies (Sylph): fly around you, shoot, heal
func _fairy_tick(p: Player, delta: float) -> void:
	collision_mask = 0   # flies over trees and walls
	_fly_t += delta
	# circle around the player and keep up, whatever happens
	var spot := p.global_position + Vector2.from_angle(_fly_t * 1.6 + float(_def.orbit)) * 34.0 + Vector2(0, -6)
	var dist := global_position.distance_to(spot)
	if dist > 500.0:
		global_position = spot
		Effect.burst(spot, Color(1, 0.8, 1), 12.0)
	else:
		global_position = global_position.move_toward(spot, maxf(float(_def.speed), dist * 5.0) * delta)
	sprite.frame = (sprite.frame / 3) * 3 + 1 + int(_fly_t * 8.0) % 2   # wings keep flapping
	# heal pulse, in or out of combat
	_pulse_t -= delta
	if _pulse_t <= 0.0:
		_pulse_t = 5.0
		if p.hp < p.max_hp * 0.9 and not p.dead:
			p.heal(p.max_hp * 0.04)
			Effect.ring(p.global_position, Color(1, 0.75, 1), 22.0, 0.4)
	# shoot the nearest enemy around the player (never wander off after it)
	_cd -= delta
	if _cd > 0.0:
		return
	var foe: Creature = null
	var bd := float(_def.range)
	for e in Skills._enemies(team):
		if e is Enemy and (e.def.get("temper", "") == "passive" or not e.hostile):
			continue
		if not p.is_foe(e):
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < bd and e.global_position.distance_to(p.global_position) < 260.0:
			bd = d
			foe = e
	if foe == null:
		return
	_cd = 0.8
	face_toward(foe.global_position)
	var dir := (foe.global_position - global_position).normalized()
	var pr := Projectile.new()
	pr.team = team
	pr.owner_creature = self
	pr.style = "orb"
	pr.color = Color(1.0, 0.7, 1.0)
	pr.position = global_position + Vector2(0, -6) + dir * 6.0
	pr.vel = dir * 460.0
	pr.max_range = float(_def.range) + 30.0
	pr.damage = damage()
	pr.hit_radius = 5.0
	pr.over_walls = true
	if p.has_milestone("will_o_wisp"):
		pr.effect = {"wisp": 1.0}
	Game.world.overlay.add_child(pr)


# ================================================================ sapper mercenary: blows up enemy buildings
var _sap_target := Vector2i(-99999, -99999)
var _sap_cd := 0.0


func _sapper_tick(p: Player, delta: float) -> bool:
	## Returns true while busy with a building (otherwise it fights / follows like any ally).
	var w := Game.world
	_sap_cd -= delta
	if _sap_target.x < -9999 or not w.can_damage_structure(_sap_target, team):
		_sap_target = Vector2i(-99999, -99999)
		var best := 300.0
		for c in w.structures_in(global_position, 300.0, team):
			var d: float = w.cell_pos(c).distance_to(global_position)
			if d < best:
				best = d
				_sap_target = c
		if _sap_target.x < -9999:
			return false
	var at := w.cell_pos(_sap_target)
	if global_position.distance_to(at) > 70.0:
		if not is_moving():
			move_to(at)
		return true
	stop()
	face_toward(at)
	if _sap_cd <= 0.0:
		_sap_cd = 2.5
		Effect.telegraph(at, Color(1, 0.55, 0.2), 40.0, 0.5)
		var t := team
		var me := self
		var dmg := damage() * 6.0
		get_tree().create_timer(0.5).timeout.connect(func():
			Effect.burst(at, Color(1, 0.55, 0.2), 40.0)
			for c in Game.world.structures_in(at, 40.0, t):
				Game.world.damage_structure(c, dmg, me if is_instance_valid(me) else null, t))
	return true
