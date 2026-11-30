class_name Creature
extends CharacterBody2D
## Anything that moves freely in the world: walks along waypoints, has HP,
## levels, status effects (slow / root / stun) and buffs. Position = feet.
## Sprite sheets: 3 cols (stand, walk1, walk2) x 4 rows (down, left, right, up).

signal died_signal

var max_hp := 100.0
var hp := 100.0
var speed := 120.0
var radius := 9.0
var level := 0            # shown above the health bar when > 0
var dead := false
var disguised := false       # disguised (e.g. a sleeping ent): can't be targeted
var display_name := ""
var team := "monster"
var facing := Vector2.DOWN
var status: Dictionary = {}   # "slow" / "root" / "stun" -> seconds left
var buff_mult := 1.0          # damage + speed multiplier (howl, enrage)
var _buff_t := 0.0
var last_moved := 0.0         # distance moved last physics frame
var _poison_dps := 0.0
var _poison_t := 0.0
var _poison_tick := 0.0
var _buff_regen_rate := 0.0
var _buff_regen_t := 0.0
var _last_cell := Vector2i(-99999, -99999)

var sprite: Sprite2D
var tint := Color.WHITE
var _waypoints: Array[Vector2] = []
var _walk_t := 0.0
var _stuck_t := 0.0
var _forced_vel := Vector2.ZERO
var _forced_t := 0.0
var _bar: Node2D
var _ts_frame := 0
var _ts_tinted := false


func _setup_body(sheet: String, layer: int, scale_k: float = 1.0) -> void:
	add_to_group("creatures")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = layer
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	shape.shape = c
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = load(sheet)
	sprite.hframes = 3
	sprite.vframes = 4
	set_sprite_scale(scale_k)
	sprite.modulate = tint
	add_child(sprite)
	_bar = HealthBar.new()
	_bar.creature = self
	_bar.z_index = 25
	add_child(_bar)
	_place_bar(scale_k)


func set_sprite_scale(k: float) -> void:
	sprite.scale = Vector2(k, k)
	sprite.offset = Vector2(0, 4.0 / k - 16.0)  # feet stay at the body position whatever the size
	if _bar:
		_place_bar(k)


func _place_bar(k: float) -> void:
	_bar.position = Vector2(0, 4.0 - 30.0 * k - 6.0)


# ---------------------------------------------------------------- status + buffs
func add_status(n: String, t: float) -> void:
	var had := has_status(n)
	status[n] = maxf(status.get(n, 0.0), t)
	if had:
		return
	if n == "stun":
		Game.float_text(global_position + Vector2(0, -36), "Stunned!", Color(1, 1, 0.5))
	elif n == "root":
		Game.float_text(global_position + Vector2(0, -36), "Rooted!", Color(0.5, 1, 0.4))
	elif n == "slow" and team == "player":
		Game.float_text(global_position + Vector2(0, -36), "Slowed", Color(0.6, 0.8, 1))


func has_status(n: String) -> bool:
	return status.get(n, 0.0) > 0.0


func can_move() -> bool:
	return not has_status("root") and not has_status("stun")


func move_mult() -> float:
	return (0.55 if has_status("slow") else 1.0) * (0.6 if has_status("inked") else 1.0) * buff_mult


func poison_immune() -> bool:
	return false


func poison(dps: float, t: float) -> void:
	if poison_immune():
		return
	if _poison_t <= 0.0:
		Game.float_text(global_position + Vector2(0, -36), "Poisoned", Color(0.7, 0.4, 1))
	_poison_dps = maxf(_poison_dps, dps)
	_poison_t = maxf(_poison_t, t)


func regen_buff(rate: float, t: float) -> void:
	_buff_regen_rate = rate
	_buff_regen_t = t
	Game.float_text(global_position + Vector2(0, -36), "Regenerating", Color(0.5, 1, 0.5))


func set_buff(mult: float, t: float) -> void:
	buff_mult = mult
	_buff_t = t


# ---------------------------------------------------------------- movement
func move_to(p: Vector2) -> bool:
	_waypoints = Game.world.find_path_points(global_position, p, radius)
	_stuck_t = 0.0
	return not _waypoints.is_empty()


func stop() -> void:
	_waypoints.clear()


func is_moving() -> bool:
	return not _waypoints.is_empty() or _forced_t > 0.0


func force_move(vel: Vector2, duration: float) -> void:
	_forced_vel = vel
	_forced_t = duration
	_waypoints.clear()


func _physics_process(delta: float) -> void:
	if dead:
		return
	# time magic: frozen = stopped completely, timeslow = only every 8th frame runs (almost frozen)
	if has_status("frozen") or has_status("timeslow"):
		_ts_frame += 1
		if has_status("frozen") or _ts_frame % 8 != 0:
			for n in ["frozen", "timeslow"]:
				if status.has(n):
					status[n] -= delta
					if status[n] <= 0.0:
						status.erase(n)
			velocity = Vector2.ZERO
			if sprite:
				sprite.modulate = Color(0.75, 0.8, 1.15) if has_status("frozen") else Color(1.1, 1.0, 0.75)
				_ts_tinted = true
			return
	if _ts_tinted:
		_ts_tinted = false
		if sprite:
			sprite.modulate = tint
	for n in status.keys():
		status[n] -= delta
		if status[n] <= 0.0:
			status.erase(n)
	if _buff_t > 0.0:
		_buff_t -= delta
		if _buff_t <= 0.0:
			buff_mult = 1.0
	var before := global_position
	var want := Vector2.ZERO
	if _forced_t > 0.0:
		_forced_t -= delta
		velocity = _forced_vel
	elif not _waypoints.is_empty() and can_move():
		var sp := speed * move_mult()
		var wp: Vector2 = _waypoints[0]
		var to := wp - global_position
		if to.length() <= sp * delta:
			_waypoints.pop_front()
			velocity = to / delta if _waypoints.is_empty() else to.normalized() * sp
		else:
			velocity = to.normalized() * sp
		want = velocity
	else:
		velocity = Vector2.ZERO
	if velocity.length() > 1.0:
		facing = velocity.normalized()
	move_and_slide()
	last_moved = global_position.distance_to(before)
	# poison + regeneration over time
	if _poison_t > 0.0:
		_poison_t -= delta
		_poison_tick -= delta
		if _poison_tick <= 0.0:
			_poison_tick = 1.0
			take_damage(_poison_dps, null)
			if dead:
				return
	if _buff_regen_t > 0.0:
		_buff_regen_t -= delta
		hp = minf(max_hp, hp + _buff_regen_rate * delta)
	# stepping onto a new tile: traps
	var c := cell()
	if c != _last_cell:
		_last_cell = c
		Game.world.trigger_trap(c, self)
		if dead:
			return
	if want != Vector2.ZERO and last_moved < speed * delta * 0.2:
		_stuck_t += delta
		if _stuck_t > 0.4:
			var goal: Vector2 = _waypoints.back()
			_stuck_t = 0.0
			if not move_to(goal):
				stop()
	else:
		_stuck_t = 0.0
	_animate(delta, velocity.length() > 5.0)
	_after_physics(delta)


func _after_physics(_delta: float) -> void:
	pass


func face_toward(p: Vector2) -> void:
	var d := p - global_position
	if d.length() > 0.5:
		facing = d.normalized()


func _animate(delta: float, walking: bool) -> void:
	if sprite == null:
		return
	var row := 0
	if absf(facing.x) > absf(facing.y):
		row = 1 if facing.x < 0 else 2
	else:
		row = 3 if facing.y < 0 else 0
	var col := 0
	if walking:
		_walk_t += delta * maxf(speed, 60.0) / 60.0
		col = 1 + int(_walk_t * 2.0) % 2
	sprite.frame = row * 3 + col


# ---------------------------------------------------------------- health
func take_damage(amount: float, _attacker: Creature = null, _melee: bool = false) -> void:
	if dead:
		return
	amount = maxf(0.0, roundf(amount))
	hp -= amount
	Game.float_text(global_position + Vector2(0, -30), str(int(amount)) if amount > 0 else "miss",
		Color(1, 0.3, 0.3) if team == "player" else Color(1, 0.9, 0.4))
	if amount > 0 and sprite:
		sprite.modulate = Color(2.5, 2.5, 2.5)
		create_tween().tween_property(sprite, "modulate", tint, 0.15)
	if hp <= 0.0:
		hp = 0.0
		die()


func heal(amount: float) -> void:
	var before := hp
	hp = minf(max_hp, hp + amount)
	if hp > before:
		Game.float_text(global_position + Vector2(0, -30), "+%d" % int(hp - before), Color(0.4, 1, 0.4))


func die() -> void:
	dead = true
	_waypoints.clear()
	died_signal.emit()


func cell() -> Vector2i:
	return Game.world.world_to_cell(global_position)


func in_reach(other: Creature, reach: float) -> bool:
	return global_position.distance_to(other.global_position) <= reach + radius + other.radius


class HealthBar extends Node2D:
	var creature: Creature

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if creature == null or creature.dead or creature.disguised:
			return
		var k := creature.hp / creature.max_hp
		var col := Color(0.2, 0.85, 0.2) if k > 0.6 else (Color(0.95, 0.8, 0.2) if k > 0.3 else Color(0.95, 0.2, 0.2))
		if creature.team == "player":
			col = Color(0.3, 0.7, 1.0) if k > 0.3 else Color(0.95, 0.2, 0.2)
		draw_rect(Rect2(-14, 0, 28, 5), Color(0, 0, 0, 0.85))
		draw_rect(Rect2(-13, 1, 26 * k, 3), col)
		if creature.get("state") == "alert":
			var fq := ThemeDB.fallback_font
			draw_string_outline(fq, Vector2(-10, -12), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, 4, Color.BLACK)
			draw_string(fq, Vector2(-10, -12), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color(1, 0.9, 0.3))
		if creature.level > 0 and creature.team != "player" and creature != Game.player:
			var f := ThemeDB.fallback_font
			var t := "%s  %d" % [creature.display_name, creature.level]
			var tc := Creature.level_color(creature.level)
			draw_string_outline(f, Vector2(-60, -2), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, 3, Color(0, 0, 0, 0.9))
			draw_string(f, Vector2(-60, -2), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, tc)


static func level_color(lvl: int) -> Color:
	## How dangerous a level looks compared to the player.
	var p := Game.player
	var diff := lvl - (p.level if p else 1)
	if diff <= -5:
		return Color(0.65, 0.65, 0.65)
	if diff <= -2:
		return Color(0.55, 1.0, 0.55)
	if diff <= 1:
		return Color(1, 1, 1)
	if diff <= 4:
		return Color(1, 0.85, 0.35)
	return Color(1, 0.4, 0.35)
