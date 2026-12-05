class_name HumanKit
extends ClassKit
## Everything only the Human has, kept out of player.gd:
##   Engineer: robots that follow and fight (Ally), repairs, sentries; Deploy Sentry / Assemble Titan Bot / Robot Army
##   Trooper:  armor, grenades, a squad of troopers (Ally); Suppressive Volley / Drop Pod / Legion Assault
##   Soldier:  fun guns (explosive / incendiary / ricochet rounds, more pellets, spin-up); Lead Storm / Grenade Spam / Doomsday Cannon
##   weapon-tree passives for Carbine / Shotgun / Minigun / Flamethrower / Riot Shield
##   the engineer's machine weapons (Drone / Battle Robot / Aircraft): the item in your hand is a machine that flies
##   or walks with you; your basic attacks and its "kit" skills are things the machine does

# engineer
var bots := {}                 # role ("scrap" / "battle" / "heavy") -> Ally
var _bot_cd := {}              # role -> seconds until rebuilt
var temps: Array = []          # sentries, titan bot, robot army, drop-pod troopers (Ally, timed)
var sentries: Array = []
var army_t := 0.0              # Robot Army: +50% robot damage
var _rebuild_cd := 0.0
# trooper
var squad := {}                # slot -> Ally
var _squad_cd := {}
var _grenade_t := 0.0
var legion_t := 0.0
# machines (the weapon in your hand)
var machines: Array = []        # Ally: 1, or 2 with Twin Drones / Wingman
var _machine_key := ""
var _machine_cd := 0.0
var overdrive_t := 0.0
var _taunt_t := 0.0
const MACHINE := {
	"drone": {"sheet": "scuttle_drone", "hp": 0.4, "speed": 210.0, "scale": 0.9, "fly": true},
	"robot": {"sheet": "security_android", "hp": 0.9, "speed": 150.0, "scale": 1.1},
	"aircraft": {"sheet": "gunship", "hp": 0.5, "speed": 230.0, "scale": 1.2, "fly": true},
}
# soldier
var _shots := 0
var storm_t := 0.0
var doom_t := 0.0
var _adren: float = 0.0        # Game.time Adrenaline ends
var _die_hard_cd := 0.0
var _untouchable_t := 0.0

const SCRAP_BOT := {"name": "Scrap Bot", "sheet": "junk_crawler", "hp": 0.35, "dmg": 0.5, "speed": 150.0, "scale": 0.9, "range": 0.0, "tint": [1.0, 0.95, 0.7]}
# the Battle Robot of the robot machine weapon, as the engineer's own robot: walks, leaps onto its target and smashes it
const BATTLE_BOT := {"name": "Battle Robot", "sheet": "security_android", "hp": 0.6, "dmg": 0.55, "speed": 150.0, "scale": 1.1, "range": 0.0, "leap": 150.0, "tint": [0.98, 0.9, 0.65]}
const HEAVY_BOT := {"name": "Heavy Bot", "sheet": "security_android", "hp": 0.9, "dmg": 0.5, "speed": 120.0, "scale": 1.15, "range": 0.0, "taunt": true, "tint": [1.0, 0.9, 0.6]}
const SENTRY := {"name": "Sentry Gun", "sheet": "sentry_turret", "hp": 0.6, "dmg": 0.7, "speed": 0.0, "scale": 1.0, "range": 250.0, "idle": true, "tint": [1.0, 0.95, 0.7]}
const TITAN_BOT := {"name": "Titan Bot", "sheet": "warden_mech", "hp": 2.5, "dmg": 1.6, "speed": 110.0, "scale": 2.0, "range": 0.0, "taunt": true, "radius": 16.0, "tint": [1.0, 0.95, 0.75]}
const ARMY_BOT := {"name": "Combat Robot", "sheet": "security_android", "hp": 0.5, "dmg": 0.6, "speed": 130.0, "scale": 1.0, "range": 0.0, "tint": [1.0, 0.95, 0.7]}
const TROOPER := {"name": "Trooper", "sheet": "trooper", "hp": 0.45, "dmg": 0.55, "speed": 130.0, "scale": 1.0, "range": 220.0, "tint": [1.0, 1.0, 1.0]}


func _ready() -> void:
	p = get_parent()


func _owns(id: String) -> bool:
	return p.skills_owned.has(id)


func _wc() -> String:
	return p.weapon_class()


func _has(id: String) -> bool:
	return p.has_milestone(id)


func _base_hp() -> float:
	return 100.0 + 14.0 * (p.level - 1)


func _col(o: String) -> Color:
	return Orders.ORDERS[o].color


func _alive(a) -> bool:
	return a != null and is_instance_valid(a) and not a.dead


func robots() -> Array:
	var out := []
	for k in bots:
		if _alive(bots[k]):
			out.append(bots[k])
	temps = temps.filter(func(a): return _alive(a))
	sentries = sentries.filter(func(a): return _alive(a))
	return out + temps.filter(func(a): return a.custom_def.get("robot", false))


func troopers() -> Array:
	var out := []
	for k in squad:
		if _alive(squad[k]):
			out.append(squad[k])
	return out + temps.filter(func(a): return _alive(a) and a.custom_def.get("trooper", false))


# ================================================================ stat hooks
func damage_mult() -> float:
	var m := 1.0
	if _has("standard_armor") and _wc() == "carbine":
		m *= 1.1
	if _has("gun_nut") and _wc() in ["shotgun", "minigun", "flamer"]:
		m *= 1.15
	if _has("robot_link"):
		m *= 1.0 + 0.03 * robots().size()
	if _has("squad_leader"):
		m *= 1.0 + 0.03 * troopers().size()
	return m


func class_mult(cls: String, skill: bool) -> float:
	return 1.2 if skill and cls == "aircraft" and _owns("ac_payload") else 1.0


func target_mult(e: Creature) -> float:
	if _has("ap_rounds") and e is Enemy and (e.def.get("traits", {}).has("armored") or e.def.get("traits", {}).has("shielded")):
		return 1.25
	return 1.0


func crit_bonus() -> float:
	var c := 0.0
	if _wc() == "carbine":
		if _owns("cb_crit"):
			c += 0.08
		if _has("drilled_aim"):
			c += 0.1
	return c


func arrow_speed_mult() -> float:
	return 1.3 if _has("drilled_aim") else 1.0


func atk_speed_mult() -> float:
	var m := 1.0
	if _wc() == "robot" and _owns("rb_servos"):
		m *= 1.15
	if _wc() == "carbine" and _owns("cb_steady"):
		m *= 1.1
	if _has("extended_mag"):
		m *= 1.15
	if p.stances.has("spin_up"):
		m *= 1.4
	if legion_t > 0.0:
		m *= 1.5
	if Game.time < _adren:
		m *= 1.2
	if _has("last_stand") and p.hp < p.max_hp * 0.3:
		m *= 1.3
	return m


func max_hp_bonus() -> float:
	var b := 0.0
	if _has("veteran"):
		b += _base_hp() * 0.15
	if _has("tough_as_nails"):
		b += _base_hp() * 0.12
	return b


func defense_bonus() -> float:
	var t := 0.0
	if _has("standard_armor"):
		t += 5.0
	if _wc() == "minigun" and _owns("mg_heavy"):
		t += 4.0
	if p.holds_class("riot_shield") and _owns("rs_heavy"):
		t += 5.0
	return t


func speed_mult() -> float:
	var m := 1.0
	if _has("jetpack"):
		m *= 1.12
	if Game.time < _adren:
		m *= 1.2
	return m


func trap_immune() -> bool:
	return _has("jetpack")


func cd_mult() -> float:
	return 0.85 if _has("efficient_builds") else 1.0


func dot_mult() -> float:
	var m := 1.0
	if _has("napalm_mix"):
		m *= 1.5
	if _wc() == "flamer" and _owns("fl_hot"):
		m *= 1.3
	return m


func summon_mult() -> float:
	var m := 1.0
	if _has("weapon_upgrades"):
		m *= 1.3
	if _has("focus_fire"):
		m *= 1.4
	if army_t > 0.0:
		m *= 1.5
	return m


# guns
func extra_pellets() -> int:
	var n := 0
	if _wc() == "shotgun":
		if _owns("sg_choke"):
			n += 2
		if _has("drum_mag"):
			n += 2
	return n


func shot_mult() -> int:
	return 3 if storm_t > 0.0 else 1


func spin_mult() -> float:
	var m := 1.0
	if _owns("mg_spin"):
		m *= 2.0
	if _has("drum_mag"):
		m *= 2.0
	return m


func basic_bounce() -> bool:
	return _has("ricochet_rounds")


func on_skill_cast(id: String, _aim: Vector2) -> void:
	match id:
		"spin_up":
			p._spin = Player.SPIN_MAX
			p._last_shot_t = Game.time


# ================================================================ hits
func on_basic_hit(t: Creature, _crit: bool) -> void:
	if not is_instance_valid(t):
		return
	var at := t.global_position
	if _has("trigger_happy"):
		for i in p.cooldowns.size():
			p.cooldowns[i] = maxf(0.0, p.cooldowns[i] - 0.2)
	if not t.dead and _has("incendiary_ammo"):
		t.poison(p.attack_damage() * 0.25 + 1.0, 3.0)
	if not t.dead and _wc() == "shotgun" and _owns("sg_knock"):
		t.force_move((t.global_position - p.global_position).normalized() * 160.0, 0.12)
	if _has("explosive_rounds"):
		_shots += 1
		if _shots % 4 == 0:
			_explode(at, 40.0, 0.7)
	if _has("grenadier") and _grenade_t <= 0.0:
		_grenade_t = 8.0
		_grenade(at)
	if doom_t > 0.0:
		_explode(at, 60.0, 1.0)


func _explode(at: Vector2, r: float, mult: float) -> void:
	Effect.burst(at, Color(1.0, 0.6, 0.25), r)
	for e in Skills.in_circle(at, r, p.team):
		Skills.hit(p, e, mult, {"class": ""}, false)


func _grenade(at: Vector2) -> void:
	var mult := 1.5 * (1.5 if _has("detonators") else 1.0)
	Effect.burst(at, Color(1.0, 0.55, 0.2), 52.0)
	for e in Skills.in_circle(at, 52.0, p.team):
		Skills.hit(p, e, mult, {"class": "", "stun": 0.5} if _has("detonators") else {"class": ""}, false)


func on_kill(_e: Enemy) -> void:
	if _has("adrenaline"):
		_adren = Game.time + 4.0
	if _has("salvage"):
		p.heal_quiet(p.max_hp * 0.05)
		for a in robots():
			a.heal(a.max_hp * 0.05)


# ================================================================ taking damage
func filter_damage(amount: float, attacker: Creature, melee: bool) -> float:
	if amount <= 0.0:
		return amount
	if _untouchable_t > 0.0:
		return 0.0
	if p.stances.has("riot_block"):
		p.gain_weapon_xp("riot_shield", amount * 0.6)
		amount *= 0.4
	if p.stances.has("phalanx"):
		amount *= 0.5
		if melee and is_instance_valid(attacker):
			attacker.take_damage(amount * 0.3, p)
	if p.holds_class("riot_shield"):
		if _owns("rs_cover") and not melee:
			amount *= 0.75
		if _has("riot_formation"):
			amount *= 0.85
	if _wc() == "flamer" and _owns("fl_proof"):
		amount *= 0.85
	if _has("tough_as_nails"):
		amount *= 0.9
	if _has("last_stand") and p.hp < p.max_hp * 0.3:
		amount *= 0.8
	if _has("shield_link"):
		var best: Creature = null
		var bd := 220.0
		for a in robots():
			var d: float = a.global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = a
		if best != null:
			best.take_damage(amount * 0.2, null)
			amount *= 0.8
	return amount


func prevent_death() -> bool:
	if _has("die_hard") and _die_hard_cd <= 0.0:
		_die_hard_cd = 90.0
		_untouchable_t = 3.0
		Game.float_text(p.global_position + Vector2(0, -52), "DIE HARD!", _col("soldier"))
		return true
	if _has("emergency_rebuild") and _rebuild_cd <= 0.0:
		_rebuild_cd = 120.0
		Game.float_text(p.global_position + Vector2(0, -52), "Emergency Rebuild!", _col("engineer"))
		call_deferred("_heal_pct", 0.3)
		return true
	return false


func _heal_pct(k: float) -> void:
	if is_instance_valid(p) and not p.dead:
		p.heal(p.max_hp * k)


# ================================================================ allies
func _spawn(def: Dictionary, at: Vector2, life: float, tag: String) -> Ally:
	var d := def.duplicate()
	d[tag] = true
	if tag == "robot":
		var hk := 1.0 + (0.4 if _has("reinforced_bots") else 0.0)
		d.hp = float(d.hp) * hk
	if d.get("fly", false):
		d["orbit"] = randf() * TAU
	var a := Ally.new()
	a.kind = "bot"
	a.custom_def = d
	a.owner_player = p
	a.permanent = life <= 0.0
	a.life = life
	a.position = at
	if tag == "robot" and _has("self_destruct"):
		a.on_expire = _bot_explode
	Game.world.ysort.add_child(a)
	return a


func _bot_explode(at: Vector2) -> void:
	if p == null or not is_instance_valid(p) or not _has("self_destruct"):
		return
	Effect.burst(at, Color(1.0, 0.6, 0.3), 50.0)
	for e in Skills.in_circle(at, 50.0, p.team):
		e.take_damage(p.attack_damage() * 1.5, p)


func _keep_up(slots: Dictionary, cds: Dictionary, wanted: Dictionary, tag: String, respawn: float, delta: float) -> void:
	## Keep the wanted permanent allies alive; a fallen one comes back after `respawn` seconds.
	for k in slots.keys():
		if not wanted.has(k) and _alive(slots[k]):
			slots[k].on_expire = Callable()
			slots[k].queue_free()
			slots.erase(k)
	for k in wanted:
		if _alive(slots.get(k)):
			continue
		if slots.has(k):   # it just fell
			slots.erase(k)
			cds[k] = respawn
		cds[k] = float(cds.get(k, 0.0)) - delta
		if float(cds[k]) <= 0.0 and Game.world != null:
			slots[k] = _spawn(wanted[k], p.global_position + Vector2(randf_range(-24, 24), randf_range(-24, 24)), 0.0, tag)
			cds[k] = 0.0


# ================================================================ machines
func machine_type() -> String:
	return String(p.weapon_def().get("machine", ""))


func _machine_ready() -> Ally:
	machines = machines.filter(func(a): return _alive(a))
	return machines[0] if not machines.is_empty() else null


func _keep_machines(delta: float) -> void:
	var mt := machine_type()
	var want := 0
	if mt != "":
		want = 2 if (mt == "drone" and _owns("dr_twin")) or (mt == "aircraft" and _owns("ac_wingman")) else 1
	var w = p.inventory.slots[Player.SLOT_WEAPON]
	var key := "%s:%d" % [String(w["id"]) if w != null and mt != "" else "", want]
	if key != _machine_key:   # weapon changed: the old machines go back in the bag
		for a in machines:
			if _alive(a):
				a.queue_free()
		machines.clear()
		_machine_key = key
		_machine_cd = 0.0
	machines = machines.filter(func(a): return _alive(a))
	if machines.size() >= want:
		return
	_machine_cd -= delta
	if _machine_cd > 0.0 or Game.world == null:
		return
	var wd := p.weapon_def()
	var d: Dictionary = MACHINE[mt].duplicate()
	d["name"] = Items.name_of(String(w["id"]))
	d["dmg"] = 0.0          # it doesn't fight on its own: your attacks and skills are what it does
	d["range"] = 0.0
	d["machine"] = true
	if wd.has("color"):
		d["tint"] = [float(wd.color[0]) * 0.5 + 0.5, float(wd.color[1]) * 0.5 + 0.5, float(wd.color[2]) * 0.5 + 0.5]
	if mt == "robot" and _owns("rb_armor"):
		d.hp = float(d.hp) * 1.5
	if d.get("fly", false):
		d["orbit"] = PI * machines.size()
	var a := Ally.new()
	a.kind = "machine"
	a.custom_def = d
	a.owner_player = p
	a.permanent = true
	a.position = p.global_position + Vector2(randf_range(-20, 20), -24)
	Game.world.ysort.add_child(a)
	machines.append(a)
	_machine_cd = 0.4 if machines.size() < want else 5.0   # a destroyed machine is rebuilt in 5s


func machine_attack(t: Creature, mult: float) -> bool:
	## Basic attacks with a machine weapon: the machine does them (drone shots, robot leaps, aircraft bombs).
	var m0 := _machine_ready()
	if m0 == null or not is_instance_valid(t):
		return false
	match machine_type():
		"drone":
			var k := 1.2 if _owns("dr_optics") else 1.0
			for i in machines.size():
				_machine_shot(machines[i], t, mult * k * (1.0 if i == 0 else 0.6))
		"robot":
			var dir: Vector2 = (t.global_position - m0.global_position).normalized()
			var land: Vector2 = t.global_position - dir * (t.radius + 14.0)
			if Game.world.is_walkable_static(Game.world.world_to_cell(land)):
				m0.global_position = land
			Effect.burst(t.global_position, Skills.CLASS_COLORS.robot, 18.0)
			p._basic_hit(t, true, mult * (1.5 if overdrive_t > 0.0 else 1.0))
		"aircraft":
			for i in machines.size():
				var spot := t.global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * 22.0)
				_drop_bomb(spot, mult)
		_:
			return false
	return true


func _machine_shot(from: Ally, t: Creature, mult: float) -> void:
	var dir := (t.global_position - from.global_position).normalized()
	var pr := Projectile.new()
	pr.team = p.team
	pr.owner_creature = p
	pr.style = "orb"
	pr.color = Skills.CLASS_COLORS.drone
	pr.position = from.global_position + dir * 8.0
	pr.vel = dir * 680.0
	pr.max_range = p.reach() + 80.0
	pr.hit_radius = 5.0
	var me := p
	pr.on_hit = func(cr: Creature):
		if cr is Creature and cr.team != me.team and is_instance_valid(me):
			me._basic_hit(cr, true, mult)
	Game.world.overlay.add_child(pr)


func _drop_bomb(spot: Vector2, mult: float) -> void:
	Effect.telegraph(spot, Skills.CLASS_COLORS.aircraft, 40.0, 0.25)
	var me := p
	get_tree().create_timer(0.25).timeout.connect(func():
		if not is_instance_valid(me):
			return
		Effect.burst(spot, Color(1.0, 0.6, 0.25), 40.0)
		for e in Skills.in_circle(spot, 40.0, me.team):
			me._basic_hit(e, true, mult * 0.8))


func kit_skill(id: String, d: Dictionary, aim: Vector2) -> bool:
	var m0 := _machine_ready()
	if m0 == null:
		p.msg("Your machine isn't ready yet.", Skills.CLASS_COLORS.get(String(d.get("class", "")), Color.WHITE))
		return false
	var col: Color = Skills.CLASS_COLORS[d.class]
	var from: Vector2 = m0.global_position
	var dir := (aim - from).normalized()
	if dir == Vector2.ZERO:
		dir = p.facing
	match id:
		"drone_laser", "strafing_run":
			Effect.lane(from, dir, float(d.length), float(d.width), col)
			for e in Skills.in_line(from, dir, float(d.length), float(d.width), p.team):
				Skills.hit(p, e, float(d.mult), d)
		"drone_shield":
			p.barrier = maxf(p.barrier, p.max_hp * 0.2)
			Effect.lane(from, (p.global_position - from).normalized(), from.distance_to(p.global_position), 4.0, col)
			Game.float_text(p.global_position + Vector2(0, -46), "Shielded", col)
		"missile_pods":
			var near := Skills.in_circle(from, 320.0, p.team)
			near.sort_custom(func(a, b): return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
			if near.is_empty():
				near = []
			for k in 4:
				var spot: Vector2 = near[k % near.size()].global_position if not near.is_empty() else aim + Vector2.from_angle(TAU * k / 4.0) * 30.0
				get_tree().create_timer(0.1 * k).timeout.connect(_missile.bind(from, spot, d))
		"drone_overload":
			var spot := p.global_position + (aim - p.global_position).limit_length(260.0)
			Effect.lane(from, (spot - from).normalized(), from.distance_to(spot), 4.0, col)
			Effect.burst(spot, Color(1.0, 0.6, 0.3), 80.0)
			for e in Skills.in_circle(spot, 80.0, p.team):
				Skills.hit(p, e, float(d.mult), d)
			m0.queue_free()
			machines.erase(m0)
			_machine_cd = 3.0
		"robot_smash":
			var land := p.global_position + (aim - p.global_position).limit_length(220.0)
			if Game.world.is_walkable_static(Game.world.world_to_cell(land)):
				m0.global_position = land
			Effect.ring(m0.global_position, col, float(d.radius), 0.35)
			for e in Skills.in_circle(m0.global_position, float(d.radius), p.team):
				Skills.hit(p, e, float(d.mult) * (1.5 if overdrive_t > 0.0 else 1.0), d)
		"robot_taunt":
			m0.taunt = true
			m0.heal(m0.max_hp * 0.5)
			_taunt_t = 5.0
			Effect.ring(m0.global_position, col, 170.0, 0.5)   # enemies within 170 go after a taunting ally
		"rocket_fists":
			if from.distance_to(aim) < 40.0:   # point blank: both fists hit right away
				_fist_boom(p, aim, d)
				_fist_boom(p, aim, d)
				return true
			for k in 2:
				var pr := Projectile.new()
				pr.team = p.team
				pr.owner_creature = p
				pr.style = "orb"
				pr.color = Color(1.0, 0.55, 0.25)
				var dd := dir.rotated(-0.12 + 0.24 * k)
				pr.position = from + dd * 10.0
				pr.vel = dd * 480.0
				pr.max_range = 300.0
				pr.hit_radius = 8.0
				var me := p
				var dc := d
				pr.on_hit = func(cr: Creature): _fist_boom(me, cr.global_position, dc)
				pr.on_impact = func(at: Vector2): _fist_boom(me, at, dc)
				Game.world.overlay.add_child(pr)
		"robot_overdrive":
			overdrive_t = 8.0
			m0.hp = m0.max_hp
			m0.set_sprite_scale(float(m0.custom_def.get("scale", 1.0)) * 1.5)
		"airstrike":
			var spot := p.global_position + (aim - p.global_position).limit_length(320.0)
			Effect.telegraph(spot, col, 110.0, 1.0)
			var me := p
			get_tree().create_timer(1.0).timeout.connect(func():
				if not is_instance_valid(me):
					return
				Effect.burst(spot, Color(1.0, 0.7, 0.3), 110.0)
				for e in Skills.in_circle(spot, 110.0, me.team):
					Skills.hit(me, e, float(d.mult), d)
					if is_instance_valid(e) and not e.dead:
						e.add_status("stun", 1.0))
		_:
			return false
	return true


func _missile(from: Vector2, spot: Vector2, d: Dictionary) -> void:
	if not is_instance_valid(p):
		return
	Effect.lane(from, (spot - from).normalized(), from.distance_to(spot), 3.0, Color(1.0, 0.6, 0.3))
	Effect.burst(spot, Color(1.0, 0.6, 0.3), 32.0)
	for e in Skills.in_circle(spot, 32.0, p.team):
		Skills.hit(p, e, float(d.mult), d)


func _fist_boom(me: Player, at: Vector2, d: Dictionary) -> void:
	if not is_instance_valid(me):
		return
	Effect.burst(at, Color(1.0, 0.55, 0.25), 40.0)
	for e in Skills.in_circle(at, 40.0, me.team):
		Skills.hit(me, e, float(d.mult) * (1.5 if overdrive_t > 0.0 else 1.0), d)


# ================================================================ ultimates
func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var at := p.global_position + (m - p.global_position).limit_length(320.0)
	if not Game.world.is_walkable_static(Game.world.world_to_cell(at)):
		at = p.global_position + dir * 30.0
	match id:
		"deploy_sentry":
			var s := _spawn(SENTRY, at, 20.0 * p.ult_power, "robot")   # mini: lasts 10s
			sentries.append(s)
			temps.append(s)
			robots()
			while sentries.size() > 2:
				var old: Ally = sentries.pop_front()
				old.on_expire = Callable()
				old.queue_free()
		"titan_bot":
			temps.append(_spawn(TITAN_BOT, at, 25.0, "robot"))
			Effect.ring(at, _col("engineer"), 50.0, 0.6)
		"robot_army":
			for k in 5:
				temps.append(_spawn(ARMY_BOT, at + Vector2.from_angle(TAU * k / 5.0) * 34.0, 20.0, "robot"))
			for a in robots():
				a.hp = a.max_hp
			army_t = 20.0
		"suppressive_volley":
			Effect.telegraph(at, _col("trooper"), 80.0, 0.4)
			for k in roundi(18 * p.ult_power):   # mini: 9 bolts
				var spot := at + Vector2.from_angle(randf() * TAU) * randf() * 80.0
				get_tree().create_timer(0.3 + 0.08 * k).timeout.connect(_volley_bolt.bind(spot))
		"drop_pod":
			Effect.telegraph(at, _col("trooper"), 70.0, 0.8)
			var me := p
			get_tree().create_timer(0.8).timeout.connect(func():
				if not is_instance_valid(me):
					return
				Effect.burst(at, Color(0.9, 0.9, 1.0), 70.0)
				for e in Skills.in_circle(at, 70.0, me.team):
					Skills.hit(me, e, 3.0, {"class": "", "stun": 1.5})
				for k in 3:
					temps.append(_spawn(TROOPER, at + Vector2.from_angle(TAU * k / 3.0) * 30.0, 20.0, "trooper")))
		"legion_assault":
			for k in 5:
				temps.append(_spawn(TROOPER, p.global_position + Vector2.from_angle(TAU * k / 5.0) * 40.0, 25.0, "trooper"))
			legion_t = 15.0
		"lead_storm":
			storm_t = 6.0 * p.ult_power
		"grenade_spam":   # a fan of grenades landing around the distance you aimed at
			var dist := clampf((m - p.global_position).length(), 60.0, 240.0)
			for k in 8:
				var a2 := dir.angle() + lerpf(-0.6, 0.6, k / 7.0)
				var spot := p.global_position + Vector2.from_angle(a2) * (dist + randf_range(-25.0, 25.0))
				Effect.telegraph(spot, Color(1.0, 0.6, 0.25), 52.0, 0.6)
				get_tree().create_timer(0.6 + 0.05 * k).timeout.connect(_grenade.bind(spot))
		"doomsday_cannon":
			doom_t = 8.0
		_:
			return false
	return true


func _volley_bolt(spot: Vector2) -> void:
	if not is_instance_valid(p):
		return
	Effect.burst(spot, Color(1.0, 0.3, 0.25), 22.0)
	for e in Skills.in_circle(spot, 30.0, p.team):
		Skills.hit(p, e, 0.8, {"class": "", "slow": 1.5})


func active_buffs() -> Array:
	var out := []
	if storm_t > 0.0:
		out.append(["skill:lead_storm", "Lead Storm: every shot fires 3 times", storm_t])
	if doom_t > 0.0:
		out.append(["skill:doomsday_cannon", "Doomsday Cannon: every shot is a big explosion", doom_t])
	if legion_t > 0.0:
		out.append(["skill:legion_assault", "Legion Assault: +50% attack speed", legion_t])
	if army_t > 0.0:
		out.append(["skill:robot_army", "Robot Army: your robots deal +50% damage", army_t])
	if Game.time < _adren:
		out.append(["skill:passive_shotgun", "Adrenaline: +20% speed and attack speed", _adren - Game.time])
	return out


# ================================================================ per frame
func _process(delta: float) -> void:
	if p == null or p.dead:
		return
	for v in ["storm_t", "doom_t", "legion_t", "army_t", "_grenade_t", "_die_hard_cd", "_untouchable_t", "_rebuild_cd"]:
		set(v, maxf(0.0, float(get(v)) - delta))
	_keep_machines(delta)
	if overdrive_t > 0.0:
		overdrive_t -= delta
		if overdrive_t <= 0.0:
			for a in machines:
				if _alive(a):
					a.set_sprite_scale(float(a.custom_def.get("scale", 1.0)))
	if _taunt_t > 0.0:
		_taunt_t -= delta
		if _taunt_t <= 0.0:
			for a in machines:
				if _alive(a):
					a.taunt = false
	if _has("field_repair"):
		if p.hp < p.max_hp:
			p.heal_quiet(p.max_hp * 0.01 * delta)
		for a in robots():
			if a.hp < a.max_hp:
				a.hp = minf(a.max_hp, a.hp + a.max_hp * 0.01 * delta)
	# engineer robots
	var want_bots := {}
	if _has("scrap_bot"):
		want_bots["scrap"] = SCRAP_BOT
	if _has("gunner_bot"):   # milestone id kept for old saves: it's the Battle Robot now
		want_bots["battle"] = BATTLE_BOT
	if _has("heavy_bot"):
		want_bots["heavy"] = HEAVY_BOT
	_keep_up(bots, _bot_cd, want_bots, "robot", 15.0, delta)
	# trooper squad
	var want_squad := {}
	if _has("squad_support"):
		want_squad["a"] = TROOPER
	if _has("second_squad"):
		want_squad["b"] = TROOPER
	_keep_up(squad, _squad_cd, want_squad, "trooper", 20.0, delta)
