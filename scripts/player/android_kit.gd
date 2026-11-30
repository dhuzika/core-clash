class_name AndroidKit
extends ClassKit
## Everything only the Android has, kept out of player.gd:
##   Juggernaut:   plating, kinetic charge, energy shield (p.barrier), self-repair; Missile Barrage / Siege Mode / Titan Mech
##   Infiltrator:  crits, optical camo, disruptor, backstab, kill switch; Cloak / System Hack / Assassination Protocol
##   Technomancer: companion drones and turrets (Ally), nanites, EMP; Deploy Turret / Swarm Protocol / Orbital Strike
##   weapon-tree passives for Mono-Blade / Power Fist / Rail Rifle / Pulse SMG / Rocket Launcher / Shield Generator

# juggernaut
var kinetic := 0.0             # 0..100
var _shield_t := 0.0
var _had_shield := false
var _failsafe_cd := 0.0
var siege_t := 0.0
var mech_t := 0.0
# infiltrator
var _crit_next := 0            # guaranteed critical hits left
var cloak_t := 0.0
var _afterimage_cd := 0.0
# technomancer
var drones: Array = []         # companion drones (Ally)
var turrets: Array = []
var _drone_cd := 0.0
var _emp_t := 10.0
var _backup_cd := 0.0

const DRONE_DEF := {"name": "Combat Drone", "sheet": "scuttle_drone", "hp": 0.3, "dmg": 0.45, "speed": 190.0, "scale": 0.8,
	"range": 210.0, "fly": true, "tint": [0.7, 1.0, 0.8]}
const TURRET_DEF := {"name": "Auto-Turret", "sheet": "sentry_turret", "hp": 0.6, "dmg": 0.7, "speed": 0.0, "scale": 1.0,
	"range": 250.0, "idle": true, "tint": [0.7, 1.0, 0.8]}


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


func summons() -> Array:
	drones = drones.filter(func(a): return is_instance_valid(a) and not a.dead)
	turrets = turrets.filter(func(a): return is_instance_valid(a) and not a.dead)
	return drones + turrets


# ================================================================ stat hooks
func damage_mult() -> float:
	var m := 1.0
	if siege_t > 0.0:
		m *= 1.8
	if mech_t > 0.0:
		m *= 1.5
	if _has("linked_minds"):
		m *= 1.0 + 0.03 * summons().size()
	return m


func class_mult(cls: String, skill: bool) -> float:
	if skill and cls == "launcher" and _owns("rl_blast"):
		return 1.2
	return 1.0


func target_mult(e: Creature) -> float:
	var m := 1.0
	if not is_instance_valid(e):
		return m
	if _has("weak_point") and e.hp > e.max_hp * 0.8:
		m *= 1.25
	if _has("backstab_protocol") and p.is_behind(e):
		m *= 1.4
	return m


func basic_mult(_t: Creature) -> float:
	var m := 1.0
	if _has("optical_camo") and p._since_combat >= 3.0:
		m *= 1.6
	if _has("kinetic_plating") and kinetic >= 100.0:
		m *= 2.0
	return m


func crit_bonus() -> float:
	var c := 0.0
	if _has("targeting_ai"):
		c += 0.1
	if _wc() == "blade" and _owns("bd_edge"):
		c += 0.1
	if _crit_next > 0 or (_has("optical_camo") and p._since_combat >= 3.0):
		c += 1.0
	return c


func atk_speed_mult() -> float:
	var m := 1.0
	if _wc() == "blade" and _owns("bd_swift"):
		m *= 1.12
	if _wc() == "smg" and _owns("smg_rapid"):
		m *= 1.15
	if _has("reactor") and p.barrier > 0.0:
		m *= 1.15
	return m


func reach_bonus() -> float:
	return 60.0 if _wc() == "rifle" and _owns("rf_scope") else 0.0


func basic_pierce() -> bool:
	return _wc() == "rifle" and _owns("rf_pierce")


func max_hp_bonus() -> float:
	return _base_hp() * 0.15 if _has("heavy_plating") else 0.0


func defense_bonus() -> float:
	var t := 0.0
	if _has("reinforced_frame"):
		t += 6.0
	if _wc() == "fist" and _owns("pf_armor"):
		t += 5.0
	if p.holds_class("shield_gen") and _owns("sg_cap"):
		t += 5.0
	return t


func dodge_bonus() -> float:
	var t := 0.0
	if _has("optical_camo") and p._since_combat >= 3.0:
		t += 0.4
	if _has("phase_dodge"):
		t += 0.1
	if cloak_t > 0.0:
		t += 0.9
	return t


func dodge_cap() -> float:
	return 0.95 if cloak_t > 0.0 else 0.6


func speed_mult() -> float:
	var m := 1.0
	if _has("overclocked_legs"):
		m *= 1.15
	if cloak_t > 0.0:
		m *= 1.5
	if _wc() == "smg" and _owns("smg_mobile"):
		m *= 1.1
	if siege_t > 0.0:
		m = 0.0
	return m


func status_mult(n: String) -> float:
	if (n == "stun" or n == "root") and _has("mag_anchor"):
		return 0.5
	return 1.0


func cd_mult() -> float:
	var m := 0.85 if _has("efficient_code") else 1.0
	if _wc() == "launcher" and _owns("rl_reload"):
		m *= 0.85
	return m


func on_skill_cast(id: String, _aim: Vector2) -> void:
	match id:
		"overshield":
			p.barrier = maxf(p.barrier, p.max_hp * 0.25)
			Game.float_text(p.global_position + Vector2(0, -46), "Overshield", Skills.CLASS_COLORS.shield_gen)
		"energy_barrier":
			if _owns("sg_recharge"):
				var i: int = p.loadout.find(id)
				if i >= 0:
					p.cooldowns[i] *= 0.7


func on_dodge() -> void:
	if _has("evasion_matrix"):
		_crit_next = maxi(_crit_next, 1)


# ================================================================ hits
func on_basic_hit(t: Creature, crit: bool) -> void:
	if not is_instance_valid(t):
		return
	var cls := _wc()
	if _crit_next > 0:
		_crit_next -= 1
	if _has("optical_camo") and p._since_combat >= 3.0:
		p._since_combat = 0.0
	if _has("kinetic_plating") and kinetic >= 100.0:
		kinetic = 0.0
		if not t.dead:
			t.force_move((t.global_position - p.global_position).normalized() * 260.0, 0.18)
		Game.float_text(t.global_position + Vector2(0, -44), "KINETIC!", _col("juggernaut"))
	if t.dead:
		_after_hit_effects(t)
		return
	# Kill Switch: finish off the nearly dead (not bosses / players)
	if _has("kill_switch") and t is Enemy and not t.def.get("traits", {}).has("boss") and t.hp < t.max_hp * 0.15:
		Game.float_text(t.global_position + Vector2(0, -44), "TERMINATED", _col("infiltrator"))
		t.take_damage(t.hp + 9999.0, p)
		return
	if _has("disruptor") and randf() < 0.12:
		t.add_status("stun", 0.8)
	if _has("nanoblades") and crit:
		t.poison(p.attack_damage() * 0.3 + 1.5, 4.0)
	if _has("crushing_weight"):
		t.add_status("slow", 1.0)
	if cls == "fist" and _owns("pf_heavy"):
		t.force_move((t.global_position - p.global_position).normalized() * 180.0, 0.14)
	_after_hit_effects(t)


func _after_hit_effects(t: Creature) -> void:
	var at := t.global_position
	if siege_t > 0.0:   # splash around the target
		Effect.ring(at, _col("juggernaut"), 50.0, 0.2)
		for e in Skills.in_circle(at, 50.0, p.team):
			if e != t:
				Skills.hit(p, e, 0.5, {"class": ""}, false)
	if mech_t > 0.0:    # the mech fires a rocket too
		Effect.burst(at, Color(1.0, 0.55, 0.25), 40.0)
		for e in Skills.in_circle(at, 40.0, p.team):
			Skills.hit(p, e, 0.8, {"class": ""}, false)


func on_kill(_e: Enemy) -> void:
	if _has("ghost_protocol"):
		for i in p.cooldowns.size():
			p.cooldowns[i] = maxf(0.0, p.cooldowns[i] - 2.0)
	if _has("recycling"):
		p.heal_quiet(p.max_hp * 0.04)
		for a in summons():
			a.heal(a.max_hp * 0.1)


func summon_mult() -> float:
	return 1.3 if _has("overclock_drones") else 1.0


# ================================================================ taking damage
func filter_damage(amount: float, attacker: Creature, melee: bool) -> float:
	if amount <= 0.0:
		return amount
	if p.stances.has("energy_barrier"):
		p.gain_weapon_xp("shield_gen", amount * 0.6)
		amount *= 0.4
	if p.stances.has("deflector_dome"):
		if not melee:
			Game.float_text(p.global_position + Vector2(0, -40), "deflected", Skills.CLASS_COLORS.shield_gen)
			return 0.0
		amount *= 0.6
	if siege_t > 0.0:
		amount *= 0.5
	if _has("steady_platform") and p._still_t >= 0.5:
		amount *= 0.8
	if _has("afterimage") and _afterimage_cd <= 0.0 and amount > p.max_hp * 0.25:
		_afterimage_cd = 12.0
		Game.float_text(p.global_position + Vector2(0, -44), "Afterimage!", _col("infiltrator"))
		return 0.0
	if _has("retaliation_protocol") and is_instance_valid(attacker) and attacker != p:
		attacker.take_damage(amount * 0.2, p)
	if _has("kinetic_plating"):
		kinetic = minf(100.0, kinetic + amount / p.max_hp * 220.0)
	return amount


func prevent_death() -> bool:
	if _has("failsafe") and _failsafe_cd <= 0.0:
		_failsafe_cd = 90.0
		p.barrier = maxf(p.barrier, p.max_hp * 0.15)
		Game.float_text(p.global_position + Vector2(0, -52), "FAILSAFE", _col("juggernaut"))
		return true
	if _has("backup_body") and _backup_cd <= 0.0:
		_backup_cd = 120.0
		Game.float_text(p.global_position + Vector2(0, -52), "Backup Body!", _col("technomancer"))
		call_deferred("_heal_pct", 0.3)
		return true
	return false


func _heal_pct(k: float) -> void:
	if is_instance_valid(p) and not p.dead:
		p.heal(p.max_hp * k)


# ================================================================ summons
func _spawn_summon(def: Dictionary, at: Vector2, life: float) -> Ally:
	var d := def.duplicate()
	if d.get("fly", false):   # flying companions circle you, each at its own angle
		d["orbit"] = TAU * float(drones.size()) / 3.0
	if _has("hardlight"):
		d.hp = float(d.hp) * 1.4
	var a := Ally.new()
	a.kind = "drone"
	a.custom_def = d
	a.owner_player = p
	a.permanent = life <= 0.0
	a.life = life
	a.position = at
	if _has("volatile_drones"):
		a.on_expire = _summon_explode
	Game.world.ysort.add_child(a)
	return a


func _summon_explode(at: Vector2) -> void:
	if p == null or not is_instance_valid(p) or not _has("volatile_drones"):
		return
	Effect.burst(at, Color(1.0, 0.6, 0.3), 50.0)
	for e in Skills.in_circle(at, 50.0, p.team):
		e.take_damage(p.attack_damage() * 1.5, p)


func drone_count() -> int:
	if not _has("companion_drone"):
		return 0
	return 1 + (1 if _has("drone_bay") else 0) + (1 if _has("drone_fleet") else 0)


# ================================================================ ultimates
func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var at := p.global_position + (m - p.global_position).limit_length(320.0)
	match id:
		"missile_barrage":
			Effect.telegraph(at, _col("juggernaut"), 100.0, 0.4)
			for k in 12:
				var spot := at + Vector2.from_angle(randf() * TAU) * randf() * 100.0
				get_tree().create_timer(0.3 + 0.08 * k).timeout.connect(_missile.bind(spot))
		"siege_mode":
			siege_t = 10.0
			p.stop()
		"titan_mech":
			mech_t = 15.0
			p.barrier = maxf(p.barrier, p.max_hp)
			p.set_sprite_scale(1.5)
		"cloak":
			cloak_t = 6.0
			_crit_next = 3
			p.target = null
		"system_hack":
			Effect.ring(p.global_position, _col("infiltrator"), 160.0, 0.5)
			for e in Skills.in_circle(p.global_position, 160.0, p.team):
				e.add_status("stun", 2.0)
				e.add_status("inked", 8.0)
				e.add_status("sunder", 8.0)
		"assassination_protocol":
			var targets := Skills.in_circle(at, 220.0, p.team)
			targets.sort_custom(func(a, b): return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
			if targets.is_empty():
				p.msg("No targets near the mouse.", _col("infiltrator"))
				return false
			for k in mini(5, targets.size()):
				get_tree().create_timer(0.15 * k).timeout.connect(_assassinate.bind(weakref(targets[k])))
		"deploy_turret":
			if not Game.world.is_walkable_static(Game.world.world_to_cell(at)):
				at = p.global_position + dir * 30.0
			turrets.append(_spawn_summon(TURRET_DEF, at, 20.0))
			summons()
			while turrets.size() > 2:
				var old: Ally = turrets.pop_front()
				old.on_expire = Callable()
				old.queue_free()
		"swarm_protocol":
			for k in 6:
				get_tree().create_timer(0.12 * k).timeout.connect(_kamikaze.bind(at))
		"orbital_strike":
			Effect.telegraph(at, Color(1.0, 0.9, 0.5), 120.0, 1.5)
			var me := p
			get_tree().create_timer(1.5).timeout.connect(func():
				if not is_instance_valid(me):
					return
				Effect.burst(at, Color(1.0, 0.95, 0.7), 120.0)
				for e in Skills.in_circle(at, 120.0, me.team):
					Skills.hit(me, e, 12.0, {"class": ""})
				Hazard.spawn(at, 90.0, 5.0, me.attack_damage() * 0.8, Color(1.0, 0.5, 0.2), me.team, me))
		_:
			return false
	return true


func _missile(spot: Vector2) -> void:
	if not is_instance_valid(p):
		return
	Effect.burst(spot, Color(1.0, 0.55, 0.25), 36.0)
	for e in Skills.in_circle(spot, 36.0, p.team):
		Skills.hit(p, e, 1.0, {"class": ""})


func _assassinate(ref: WeakRef) -> void:
	var e = ref.get_ref()
	if e == null or e.dead or not is_instance_valid(p) or p.dead:
		return
	var behind: Vector2 = e.global_position + (e.global_position - p.global_position).normalized() * 22.0
	if Game.world.is_walkable_static(Game.world.world_to_cell(behind)):
		Effect.burst(p.global_position, _col("infiltrator"), 16.0)
		p.global_position = behind
	Skills.hit(p, e, 4.0, {"class": ""})
	Effect.burst(e.global_position if is_instance_valid(e) else behind, _col("infiltrator"), 22.0)


func _kamikaze(at: Vector2) -> void:
	if not is_instance_valid(p):
		return
	var near := Skills.in_circle(at, 220.0, p.team)
	var spot := at + Vector2.from_angle(randf() * TAU) * randf() * 60.0
	if not near.is_empty():
		spot = near[randi() % near.size()].global_position
	Effect.lane(p.global_position, (spot - p.global_position).normalized(), p.global_position.distance_to(spot), 3.0, _col("technomancer"))
	Effect.burst(spot, Color(1.0, 0.6, 0.3), 48.0)
	for e in Skills.in_circle(spot, 48.0, p.team):
		Skills.hit(p, e, 2.0, {"class": ""})


func active_buffs() -> Array:
	var out := []
	if siege_t > 0.0:
		out.append(["skill:siege_mode", "Siege Mode: rooted, +80% damage, 50% less damage taken, splash hits", siege_t])
	if mech_t > 0.0:
		out.append(["skill:titan_mech", "Titan Mech: big shield, +50% damage, rockets on every hit", mech_t])
	if cloak_t > 0.0:
		out.append(["skill:cloak", "Cloaked: +90%% dodge, +50%% speed, %d sure crits" % _crit_next, cloak_t])
	if _has("kinetic_plating") and kinetic >= 100.0:
		out.append(["skill:passive_fist", "Kinetic Plating charged: next hit x2", 0.0])
	return out


# ================================================================ per frame
func _process(delta: float) -> void:
	if p == null or p.dead:
		return
	for v in ["_failsafe_cd", "_afterimage_cd", "_backup_cd", "cloak_t", "_drone_cd"]:
		set(v, maxf(0.0, float(get(v)) - delta))
	if siege_t > 0.0:
		siege_t -= delta
		p.stop()
	if mech_t > 0.0:
		mech_t -= delta
		if mech_t <= 0.0:
			p.set_sprite_scale(1.0)
	# energy shield (Shield Matrix) and Overload Core
	if _has("shield_matrix"):
		_shield_t -= delta
		if _shield_t <= 0.0:
			_shield_t = 20.0
			p.barrier = maxf(p.barrier, p.max_hp * 0.15)
	if _had_shield and p.barrier <= 0.0 and _has("overload_core"):
		Effect.burst(p.global_position, Color(0.5, 0.85, 1.0), 80.0)
		for e in Skills.in_circle(p.global_position, 80.0, p.team):
			e.take_damage(p.attack_damage() * 2.0, p)
	_had_shield = p.barrier > 0.0
	# repair
	if _has("self_repair") and p.hp < p.max_hp * 0.4:
		p.heal_quiet(p.max_hp * 0.02 * delta)
	if _has("nanite_repair"):
		if p.hp < p.max_hp:
			p.heal_quiet(p.max_hp * 0.01 * delta)
		for a in summons():
			if a.hp < a.max_hp:
				a.hp = minf(a.max_hp, a.hp + a.max_hp * 0.01 * delta)
	# EMP pulse
	if _has("emp_pulse"):
		_emp_t -= delta
		if _emp_t <= 0.0:
			_emp_t = 10.0
			var hit := Skills.in_circle(p.global_position, 110.0, p.team)
			if not hit.is_empty():
				Effect.ring(p.global_position, Color(0.5, 0.85, 1.0), 110.0, 0.4)
			for e in hit:
				e.add_status("slow", 1.5)
	# companion drones: keep the right number flying
	summons()
	var want := drone_count()
	while drones.size() > want:
		var old: Ally = drones.pop_back()
		old.on_expire = Callable()
		old.queue_free()
	if drones.size() < want and _drone_cd <= 0.0 and Game.world != null:
		drones.append(_spawn_summon(DRONE_DEF, p.global_position + Vector2(randf_range(-20, 20), -20), 0.0))
		_drone_cd = 15.0 if drones.size() >= want else 0.5
