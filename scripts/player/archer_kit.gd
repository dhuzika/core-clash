class_name ArcherKit
extends ClassKit
## Everything only the Archer has, kept out of player.gd:
##   the horse (Outrider), Tailwind (Sylph), venom stacks and trap tricks (Trickster)
##   and all nine archer ultimates. Player calls in through small hooks.

# horse
var horse_hp := 0.0
var horse_respawn := 0.0
var horse_look := "horse"      # horse / nightmare_horse / dragon
var _horse: Sprite2D
var _jump_cd := 0.0
var _hooves_cd := 0.0
var _momentum := 0.0
var _drive_hit: Dictionary = {}
var _bond_t := 0.0
# ultimates
var nightmare_t := 0.0
var dragon_t := 0.0
var skygod_t := 0.0
var _blink_cd := 0.0
var _fire_cd := 0.0
var _rain_cd := 0.0
# sylph
var tailwind := 0
var _wind_t := 0.0
var _still := 0.0
var feather_t := 0.0
var gusts := 0
var _fae_cd := 0.0
# trickster
var _trap_arrow_cd := 0.0
var _auto_t := 0.0


func _ready() -> void:
	p = get_parent()
	_horse = Sprite2D.new()
	_horse.hframes = 3
	_horse.vframes = 4
	_horse.visible = false
	p.add_child(_horse)
	p.move_child(_horse, p.sprite.get_index())   # drawn under the rider
	horse_hp = horse_max()


func horse_max() -> float:
	var m := p.max_hp * 0.7 * (1.0 + p.order_minor("horse_hp"))
	if p.has_milestone("barding"):
		m *= 1.5
	if p.has_milestone("warhorse"):
		m *= 2.0
	return m


# ================================================================ the horse
func toggle_mount() -> void:
	if mounted:
		dismount()
		return
	if not p.has_milestone("call_horse"):
		Game.message("You need the Outrider's Call Horse (5 points) to ride.", Color(1, 0.75, 0.5))
		return
	if horse_respawn > 0.0:
		Game.message("Your horse is still recovering (%ds)." % ceili(horse_respawn), Color(1, 0.75, 0.5))
		return
	mount()


func mount() -> void:
	if mounted:
		return
	mounted = true
	_horse.visible = true
	_set_horse_look()
	Effect.burst(p.global_position, Color(0.8, 0.6, 0.4), 24.0)
	if p.has_milestone("rearing"):
		Effect.ring(p.global_position, Orders.ORDERS.outrider.color, 70.0, 0.4)
		for e in Skills.in_circle(p.global_position, 70.0, p.team):
			e.add_status("stun", 1.0)


func dismount() -> void:
	mounted = false
	nightmare_t = 0.0
	dragon_t = 0.0
	_horse.visible = false
	p.sprite.offset.y = 4.0 - 16.0


func _set_horse_look() -> void:
	horse_look = "dragon" if dragon_t > 0.0 else ("nightmare_horse" if nightmare_t > 0.0 else "horse")
	_horse.texture = load("res://assets/creatures/%s.png" % horse_look)
	var k := 2.0 if horse_look == "dragon" else 1.45
	_horse.scale = Vector2(k, k)
	_horse.offset = Vector2(0, 4.0 / k - 16.0)


func _horse_fell() -> void:
	dismount()
	horse_respawn = 40.0
	horse_hp = horse_max()
	Game.message("Your horse falls! It'll be back in 40s.", Color(1, 0.6, 0.4))
	Effect.burst(p.global_position, Color(0.7, 0.5, 0.35), 30.0)
	if p.has_milestone("unbreakable_bond"):
		p._invuln_t = 4.0
		_bond_t = 4.0
		Game.float_text(p.global_position + Vector2(0, -50), "Unbreakable Bond!", Orders.ORDERS.outrider.color)


func jump(m: Vector2) -> void:
	if not mounted or not p.has_milestone("horse_jump") or _jump_cd > 0.0 or not p.can_move():
		return
	var dir := (m - p.global_position).normalized()
	var land := p.global_position + dir * 120.0
	var tries := 0
	while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 8:
		land -= dir * 12.0
		tries += 1
	if land.distance_to(p.global_position) < 30.0:
		return
	_jump_cd = 5.0
	p.vault_to(land)


func try_blink(m: Vector2) -> bool:
	## Nightmare Steed: right clicks blink toward the mouse.
	if nightmare_t <= 0.0:
		return false
	if _blink_cd > 0.0:
		return false
	var w := Game.world
	var dir := (m - p.global_position).normalized()
	var land := p.global_position + dir * minf(130.0, m.distance_to(p.global_position))
	var tries := 0
	while not w.is_walkable_static(w.world_to_cell(land)) and tries < 10:
		land -= dir * 12.0
		tries += 1
	if not w.is_walkable_static(w.world_to_cell(land)):
		return false
	_blink_cd = 0.5
	Effect.burst(p.global_position, Color(0.4, 0.9, 0.6), 18.0)
	p.global_position = land
	p._last_cell = p.cell()
	p.stop()
	Effect.burst(land, Color(0.4, 0.9, 0.6), 18.0)
	return true


# ================================================================ hooks from Player
func speed_mult() -> float:
	var m := 1.0
	if mounted:
		m *= 2.2 if dragon_t > 0.0 else 1.6
	if _bond_t > 0.0:
		m *= 1.5
	m *= 1.0 + 0.03 * tailwind
	return m


func dodge_bonus() -> float:
	var d := 0.0
	if mounted and p.has_milestone("trick_riding"):
		d += 0.18
	if p.has_milestone("zephyr"):
		d += 0.12
	return d


func trap_immune() -> bool:
	return feather_t > 0.0 or skygod_t > 0.0 or (mounted and p.has_milestone("horse_jump")) or dragon_t > 0.0


func can_shoot_moving() -> bool:
	return mounted or skygod_t > 0.0 or (p.weapon_class() == "shortbow" and p.skills_owned.has("sb_kite"))


func arrow_speed_mult() -> float:
	return 1.0 + 0.04 * tailwind


func filter_damage(amount: float, attacker: Creature, melee: bool) -> float:
	if skygod_t > 0.0 and melee:
		Game.float_text(p.global_position + Vector2(0, -40), "out of reach", Color(0.8, 1, 0.9))
		return 0.0
	if p.has_milestone("fae_shield") and _fae_cd <= 0.0 and p.hp - amount < p.max_hp * 0.3:
		_fae_cd = 60.0
		p.barrier = maxf(p.barrier, p.max_hp * 0.25)
		Effect.ring(p.global_position, Orders.ORDERS.sylph.color, 30.0, 0.5)
		Game.float_text(p.global_position + Vector2(0, -50), "Fae Shield!", Orders.ORDERS.sylph.color)
	if mounted and amount > 0.0:
		if nightmare_t > 0.0 or dragon_t > 0.0:
			return amount * 0.5   # the steed shrugs off half, and can't fall
		var share := 0.5 if p.has_milestone("barding") else 0.25
		horse_hp -= amount * share
		if horse_hp <= 0.0:
			_horse_fell()
		return amount * (1.0 - share)
	return amount


func basic_mult(t: Creature) -> float:
	var m := 1.0
	if p.has_milestone("parthian_shot") and p.velocity.length() > 20.0 and p.velocity.dot(t.global_position - p.global_position) < 0.0:
		m *= 1.25
	if p.has_milestone("momentum"):
		m *= 1.0 + 0.05 * minf(_momentum, 6.0)
	if p.has_milestone("updraft") and tailwind >= 5:
		m *= 1.15
	return m


func cd_tick_mult() -> float:
	return 1.5 if mounted and p.has_milestone("endless_ride") else 1.0


func crit_bonus() -> float:
	var c := 0.0
	if p.weapon_class() == "shortbow" and p.skills_owned.has("sb_crit"):
		c += 0.12
	return c


func on_basic_hit(t: Creature, crit: bool) -> void:
	if not is_instance_valid(t) or t.dead:
		return
	# Sylph
	if p.has_milestone("gust_shot"):
		gusts += 1
		if gusts % 4 == 0:
			_knock(t, (t.global_position - p.global_position).normalized(), 220.0)
	if crit and p.has_milestone("skys_favor"):
		Effect.ring(t.global_position, Orders.ORDERS.sylph.color, 50.0, 0.3)
		for e in Skills.in_circle(t.global_position, 50.0, p.team):
			if is_instance_valid(e) and not e.dead:
				e.take_damage(p.attack_damage() * 0.5, p)
				if is_instance_valid(e) and not e.dead:
					_knock(e, (e.global_position - t.global_position).normalized(), 160.0)
	# Trickster
	if not is_instance_valid(t) or t.dead:
		return
	if p.has_milestone("venom_arrows"):
		var st: int = mini(int(t.get_meta("venom", 0)) + 1, 5)
		t.set_meta("venom", st)
		t.poison(p.attack_damage() * 0.08 * st + 1.0, 5.0)
		if st >= 5 and p.has_milestone("paralysis"):
			t.set_meta("venom", 0)
			t.add_status("stun", 1.5)
			Game.float_text(t.global_position + Vector2(0, -46), "Paralyzed!", Orders.ORDERS.trickster.color)
	if p.has_milestone("trap_arrow") and _trap_arrow_cd <= 0.0 and is_instance_valid(t) and not t.dead:
		_trap_arrow_cd = 6.0
		t.add_status("root", 1.5)
		var c := Game.world.world_to_cell(t.global_position)
		if Game.world.get_object(c) == 0:
			Game.world.place_temp(c, Defs.O_WEB_TRAP, 10.0)


func _knock(e: Creature, dir: Vector2, force: float) -> void:
	e.force_move(dir * force, 0.18)
	if p.has_milestone("gale_force") and e is Enemy:
		e.launched_t = 0.3


func on_move_skill(from: Vector2) -> void:
	if p.has_milestone("featherfall"):
		feather_t = 1.5
	if p.has_milestone("decoy_dodge"):
		_decoy(from, 3.0, false)


func _decoy(at: Vector2, life: float, burst: bool) -> Ally:
	var a := Ally.new()
	a.owner_player = p
	a.kind = "decoy"
	a.life = life
	a.position = at
	Game.world.ysort.add_child(a)
	if burst:
		a.on_expire = _poison_burst
	return a


func _poison_burst(at: Vector2) -> void:
	Effect.burst(at, Color(0.6, 0.9, 0.3), 50.0)
	Hazard.spawn(at, 64.0, 4.0, p.attack_damage() * 0.5 + 4.0, Color(0.55, 0.9, 0.3), p.team, p)
	for e in Skills.in_circle(at, 64.0, p.team):
		e.poison(p.attack_damage() * 0.4, 5.0)
		e.add_status("root", 1.5)


func active_buffs() -> Array:
	var out := []
	if skygod_t > 0.0:
		out.append(["skill:wrath_sky_god", "Wrath of the Sky God: melee and traps can't touch you", skygod_t])
	if nightmare_t > 0.0:
		out.append(["skill:nightmare_steed", "Nightmare Steed: your horse can't be hurt, right click blinks", nightmare_t])
	if dragon_t > 0.0:
		out.append(["skill:dragon_rider", "Dragon Rider: fireballs and extreme speed", dragon_t])
	return out


# ================================================================ ultimates
func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var col: Color = Orders.ORDERS[Orders.ult_def(id).order].color
	match id:
		"cyclone":
			var t := Tornado.new()
			t.position = p.global_position + (m - p.global_position).limit_length(260.0)
			t.kit = self
			t.life *= p.ult_power   # mini: 2s, a smaller funnel
			t.radius *= 0.75 if p.ult_power < 1.0 else 1.0
			Game.world.overlay.add_child(t)
		"fairy_court":
			var z := FairyCourt.new()
			z.position = p.global_position
			z.kit = self
			Game.world.overlay.add_child(z)
		"wrath_sky_god":
			skygod_t = 12.0
			Effect.ring(p.global_position, col, 80.0, 0.6)
			Game.message("You rise on the winds of the Sky God!", col)
		"trample":
			if horse_respawn <= 0.0:
				mount()
			var start := p.global_position
			var land := start + dir * (260.0 if p.ult_power >= 1.0 else 180.0)
			var tries := 0
			while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 20:
				land -= dir * 12.0
				tries += 1
			for e in Skills.in_line(start, dir, start.distance_to(land) + 20.0, 56.0, p.team):
				Skills.hit(p, e, 3.2 * p.ult_power, {"class": "", "stun": 1.5 * p.ult_power})
				if is_instance_valid(e) and not e.dead:
					_knock(e, dir.orthogonal() * (1.0 if randf() < 0.5 else -1.0), 240.0)
			p.collision_mask = 0
			p._vault_t = 0.45
			p._vault_len = 0.45
			p.force_move((land - start) / 0.45, 0.45)
			Effect.lane(start, dir, start.distance_to(land), 40.0, col)
		"nightmare_steed":
			if horse_respawn > 0.0:
				horse_respawn = 0.0
			mount()
			nightmare_t = 14.0
			_set_horse_look()
			Effect.burst(p.global_position, Color(0.3, 0.9, 0.5), 50.0)
			Game.message("Your horse rises as a NIGHTMARE STEED! Right click to blink.", Color(0.4, 0.95, 0.6))
		"dragon_rider":
			horse_respawn = 0.0
			mount()
			dragon_t = 14.0
			_set_horse_look()
			Effect.burst(p.global_position, Color(1, 0.5, 0.2), 70.0)
			Game.message("Your horse becomes a DRAGON!", Color(1, 0.55, 0.25))
		"puppet_show":
			var n_dec := 3 if p.ult_power >= 1.0 else 2   # mini: 2 decoys
			for k in n_dec:
				var at := p.global_position + (m - p.global_position).limit_length(240.0) + Vector2.from_angle(TAU * k / n_dec) * 34.0
				_decoy(at, 1.5, true)
			Effect.burst(m, col, 40.0)
		"mirage_snare":
			var s := MirageSnare.new()
			s.position = p.global_position + dir * 20.0
			s.kit = self
			Game.world.overlay.add_child(s)
			Game.message("A mischievous lantern-imp goes hunting...", col)
		"phantom_titan":
			var a := Ally.new()
			a.owner_player = p
			a.kind = "titan"
			a.life = 20.0
			a.position = p.global_position + dir * 50.0
			Game.world.ysort.add_child(a)
			Effect.burst(a.position, col, 80.0)
			Game.message("A PHANTOM TITAN steps out of thin air!", col)
		_:
			return false
	return true


# ================================================================ tick
func _process(delta: float) -> void:
	if p == null or p.dead:
		if mounted:
			dismount()
		return
	horse_respawn = maxf(0.0, horse_respawn - delta)
	_jump_cd -= delta
	_hooves_cd -= delta
	_blink_cd -= delta
	_fae_cd -= delta
	_trap_arrow_cd -= delta
	feather_t -= delta
	_bond_t -= delta
	if feather_t > 0.0:
		p.status.erase("slow")
		p.status.erase("root")
	var moving := p.velocity.length() > 20.0
	# Tailwind
	if p.has_milestone("tailwind"):
		if moving:
			_still = 0.0
			_wind_t += delta
			if _wind_t >= 0.8 and tailwind < 5:
				_wind_t = 0.0
				tailwind += 1
		else:
			_still += delta
			if _still > 1.0:
				tailwind = 0
	else:
		tailwind = 0
	# riding
	if mounted:
		var row := p.sprite.frame / 3
		_horse.frame = p.sprite.frame
		_horse.flip_h = false
		p.sprite.offset.y = (4.0 - 16.0) - (16.0 if horse_look == "dragon" else 10.0)
		if moving:
			_momentum = minf(_momentum + delta, 6.0)
		else:
			_momentum = maxf(0.0, _momentum - delta * 3.0)
		if p.has_milestone("warhorse"):
			horse_hp = minf(horse_max(), horse_hp + horse_max() * 0.01 * delta)
		if p.has_milestone("hooves") and _hooves_cd <= 0.0:
			for e in Skills.in_circle(p.global_position, 40.0, p.team):
				if (e.global_position - p.global_position).dot(p.facing) < 0.0:
					_hooves_cd = 2.0
					Skills.hit(p, e, 0.8, {"class": ""})
					if is_instance_valid(e) and not e.dead:
						_knock(e, (e.global_position - p.global_position).normalized(), 200.0)
		if p.has_milestone("drive_by") and p.velocity.length() > 150.0:
			for k in _drive_hit.keys():
				_drive_hit[k] -= delta
				if _drive_hit[k] <= 0.0:
					_drive_hit.erase(k)
			for e in Skills.in_circle(p.global_position, 34.0, p.team):
				if not _drive_hit.has(e.get_instance_id()):
					_drive_hit[e.get_instance_id()] = 1.0
					Skills.hit(p, e, 0.6, {"class": ""})
		if nightmare_t > 0.0:
			nightmare_t -= delta
			if nightmare_t <= 0.0:
				_set_horse_look()
		if dragon_t > 0.0:
			dragon_t -= delta
			_fire_cd -= delta
			if _fire_cd <= 0.0:
				var t: Creature = p.nearest_enemy(p.global_position, 320.0)
				if t != null:
					_fire_cd = 0.4
					var d := {"class": "", "mult": 1.4, "explode": 52.0, "bleed": 3.0, "speed": 480.0, "range": 340.0, "style": "orb"}
					Skills.fire_shot(p, d, (t.global_position - p.global_position).normalized(), Color(1, 0.45, 0.1), p.global_position + Vector2(0, -16), 0, [])
			if dragon_t <= 0.0:
				_set_horse_look()
	# Sky God: arrows from the sky
	if skygod_t > 0.0:
		skygod_t -= delta
		p.sprite.offset.y = (4.0 - 16.0) - 16.0 - sin(skygod_t * 3.0) * 3.0
		_rain_cd -= delta
		if _rain_cd <= 0.0:
			_rain_cd = 0.2
			var es := Skills.in_circle(p.global_position, 280.0, p.team)
			if not es.is_empty():
				var e: Creature = es[randi() % es.size()]
				Effect.lane(e.global_position + Vector2(0, -90), Vector2.DOWN, 90.0, 4.0, Orders.ORDERS.sylph.color)
				Skills.hit(p, e, 1.1, {"class": ""})
		if skygod_t <= 0.0 and not mounted:
			p.sprite.offset.y = 4.0 - 16.0
	# shooting on the move (riding, Run and Gun, Barrage is in Player)
	if p.weapon_def().get("ranged", false) and can_shoot_moving() and moving and p.target == null:
		_auto_t -= delta
		if _auto_t <= 0.0 and p._attack_cd <= 0.0:
			var t: Creature = p.nearest_enemy(p.global_position, p.reach())
			if t != null and (not t is Enemy or t.hostile):
				p.fire_arrow(t, 1.0)
				p._attack_cd = p.attack_speed()
				_auto_t = 0.1
