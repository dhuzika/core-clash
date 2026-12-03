class_name AndroidKit
extends ClassKit
## Everything only the Android has, kept out of player.gd:
##   Juggernaut:   plating, kinetic charge, energy shield (p.barrier), self-repair; Missile Barrage / Siege Mode / Titan Mech
##   Infiltrator:  crits, optical camo, disruptor, backstab, kill switch; Cloak / System Hack / Assassination Protocol
##   Exterminator: target lock, relentless, endoskeleton, reboot; Turret Mode / Overkill / Total Annihilation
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
# exterminator
var _locked: WeakRef = null     # Target Lock: the last enemy you hit
var turret_t := 0.0            # Turret Mode
var _turret_dir := Vector2.RIGHT
var _turret_target: WeakRef = null
var _turret_tick := 0.0
var _chip: Dictionary = {}      # natural obstacle cell -> bullets it has taken
var overkill_t := 0.0
var annihilate_t := 0.0
var endo := false              # Endoskeleton exposed
var _adapt: Array = []         # Game.time each Adaptive Armor stack ends
var _reboot_cd := 0.0
var reboot_t := 0.0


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


func _is(ref: WeakRef, e: Creature) -> bool:
	return ref != null and ref.get_ref() == e


# ================================================================ stat hooks
func damage_mult() -> float:
	var m := 1.0
	if siege_t > 0.0:
		m *= 1.8
	if mech_t > 0.0:
		m *= 1.5
	if endo:
		m *= 1.3
	if annihilate_t > 0.0:
		m *= 1.6
	if _has("heavy_arsenal") and _wc() in ["rifle", "smg", "launcher"]:
		m *= 1.15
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
	if _has("target_lock") and _is(_locked, e):
		m *= 1.15
	if _has("thermal_vision") and e.hp < e.max_hp * 0.3:
		m *= 1.2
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
	if _has("thermal_vision"):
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
	if overkill_t > 0.0:
		m *= 1.8
	return m


func reach_bonus() -> float:
	return 60.0 if _wc() == "rifle" and _owns("rf_scope") else 0.0


func basic_pierce() -> bool:
	return (_wc() == "rifle" and _owns("rf_pierce")) or overkill_t > 0.0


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
	if _has("adaptive_armor"):
		_adapt = _adapt.filter(func(x): return x > Game.time)
		t += _adapt.size()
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
	if siege_t > 0.0 or turret_t > 0.0:
		m = 0.0
	return m


func status_mult(n: String) -> float:
	if annihilate_t > 0.0 and n in ["stun", "root", "slow"]:
		return 0.0
	if n == "slow" and _has("relentless"):
		return 0.0
	var k := 1.0
	if n == "stun" or n == "root":
		if _has("mag_anchor"):
			k *= 0.5
		if _has("relentless"):
			k *= 0.5
	return k


func cd_mult() -> float:
	var m := 1.0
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
	if _has("target_lock"):
		_locked = weakref(t)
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
	if _has("crushing_weight") or overkill_t > 0.0:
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
	if mech_t > 0.0 or annihilate_t > 0.0:    # the mech's rocket / the war frame's explosive rounds
		Effect.burst(at, Color(1.0, 0.55, 0.25), 40.0)
		for e in Skills.in_circle(at, 40.0, p.team):
			Skills.hit(p, e, 0.8 if mech_t > 0.0 else 0.6, {"class": ""}, false)


func on_kill(e: Enemy) -> void:
	if _has("ghost_protocol"):
		for i in p.cooldowns.size():
			p.cooldowns[i] = maxf(0.0, p.cooldowns[i] - 2.0)
	if _has("cold_calculation"):
		p.heal_quiet(p.max_hp * 0.05)
		p._attack_cd = 0.0
	if _has("exterminate") and is_instance_valid(e):
		Effect.ring(e.global_position, _col("exterminator"), 90.0, 0.3)
		for o in Skills.in_circle(e.global_position, 90.0, p.team):
			o.add_status("slow", 3.0)
			o.add_status("weaken", 3.0)


func on_skill_hit(e: Creature, _d: Dictionary) -> void:
	if _has("target_lock") and is_instance_valid(e):
		_locked = weakref(e)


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
	if reboot_t > 0.0:
		return 0.0
	if endo:
		amount *= 0.75
	if annihilate_t > 0.0:
		amount *= 0.6
	if _has("no_pain"):
		amount *= 0.85
	if _has("intimidation") and is_instance_valid(attacker) and attacker.global_position.distance_to(p.global_position) <= 160.0:
		amount *= 0.85
	if _has("adaptive_armor"):
		_adapt.append(Game.time + 8.0)
		if _adapt.size() > 10:
			_adapt.pop_front()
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
	if _has("reboot") and _reboot_cd <= 0.0:
		_reboot_cd = 120.0
		reboot_t = 2.0
		p.stop()
		p.target = null
		Game.float_text(p.global_position + Vector2(0, -52), "REBOOTING...", _col("exterminator"))
		return true
	return false


func _heal_pct(k: float) -> void:
	if is_instance_valid(p) and not p.dead:
		p.heal(p.max_hp * k)


# ================================================================ ultimates
func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var at := p.global_position + (m - p.global_position).limit_length(320.0)
	match id:
		"missile_barrage":
			Effect.telegraph(at, _col("juggernaut"), 100.0, 0.4)
			for k in roundi(12 * p.ult_power):   # mini: 6 missiles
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
			cloak_t = 6.0 * p.ult_power
			_crit_next = 3 if p.ult_power >= 1.0 else 2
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
		"turret_mode":
			var best: Creature = null
			var bd := 280.0
			for e in Skills.in_circle(m, 280.0, p.team):
				var d: float = e.global_position.distance_to(m)
				if d < bd:
					bd = d
					best = e
			_turret_target = weakref(best) if best != null else null
			_turret_dir = dir
			turret_t = 6.0 * p.ult_power
			_turret_tick = 0.0
			p.stop()
			p.target = null
			Game.float_text(p.global_position + Vector2(0, -52), "TURRET MODE", _col("exterminator"))
		"overkill":
			overkill_t = 6.0
		"total_annihilation":
			annihilate_t = 12.0
			p.set_sprite_scale(1.4)
			for st in ["stun", "root", "slow"]:
				p.status.erase(st)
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


const TURRET_RATE := 0.06       # a bullet every 0.06s (~100 in 6s)
const TURRET_SPEED := 900.0
const TURRET_MULT := 0.45        # of your attack, per bullet
const TURRET_BUILDING_MULT := 3.0
const CHIP_HITS := 5             # bullets to break a tree / rock


func _turret_fire(delta: float) -> void:
	turret_t -= delta
	p.stop()
	var t = _turret_target.get_ref() if _turret_target != null else null
	if t != null and not t.dead:
		_turret_dir = (t.global_position - p.global_position).normalized()
	p.face_toward(p.global_position + _turret_dir)
	_turret_tick -= delta
	while _turret_tick <= 0.0:
		_turret_tick += TURRET_RATE
		var dir := _turret_dir.rotated(randf_range(-0.05, 0.05))
		var pr := Projectile.new()
		pr.team = p.team
		pr.owner_creature = p
		pr.style = "arrow"
		pr.position = p.global_position + Vector2(0, -8) + dir * 12.0
		pr.vel = dir * TURRET_SPEED
		pr.max_range = 360.0
		pr.damage = p.attack_damage() * TURRET_MULT * damage_mult()
		pr.hit_radius = 4.0
		pr.color = Color(1.0, 0.85, 0.4)
		var me := p
		var dmg := pr.damage
		pr.on_impact = func(at: Vector2): _bullet_impact(me, at + dir * 4.0, dmg)
		Game.world.overlay.add_child(pr)


func _bullet_impact(me: Player, at: Vector2, dmg: float) -> void:
	## Bullets chew through what stopped them: enemy buildings take extra damage, trees and rocks break after a few.
	if not is_instance_valid(me):
		return
	var w := Game.world
	var c := w.world_to_cell(at)
	if w.can_damage_structure(c, me.team):
		w.damage_structure(c, dmg * TURRET_BUILDING_MULT, me)
		return
	var od := Defs.obj(w.get_object(c))
	if od.has("harvest") and od.get("block", false) and not od.has("build"):
		_chip[c] = int(_chip.get(c, 0)) + 1
		if _chip[c] >= CHIP_HITS:
			_chip.erase(c)
			Effect.burst(w.cell_pos(c), od.get("color", Color(0.6, 0.5, 0.4)), 18.0)
			w.set_object(c, int(od.harvest.get("becomes", 0)))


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
	if turret_t > 0.0:
		out.append(["skill:turret_mode", "Turret Mode: rooted, firing a stream of bullets", turret_t])
	if overkill_t > 0.0:
		out.append(["skill:overkill", "Overkill: +80% attack speed, piercing, slowing shots", overkill_t])
	if annihilate_t > 0.0:
		out.append(["skill:total_annihilation", "Total Annihilation: unstoppable, +60% damage, explosive hits", annihilate_t])
	if endo:
		out.append(["skill:passive_blade", "Endoskeleton exposed: +30% damage, 25% less damage taken", 0.0])
	if reboot_t > 0.0:
		out.append(["skill:passive_shield_gen", "Rebooting...", reboot_t])
	return out


# ================================================================ per frame
func _process(delta: float) -> void:
	if p == null or p.dead:
		return
	for v in ["_failsafe_cd", "_afterimage_cd", "_reboot_cd", "cloak_t", "overkill_t"]:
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
	if _has("self_rebuild") and p.hp < p.max_hp * 0.5:
		p.heal_quiet(p.max_hp * 0.015 * delta)
	# exterminator
	if reboot_t > 0.0:
		reboot_t -= delta
		p.stop()
		if reboot_t <= 0.0:
			p.hp = maxf(p.hp, p.max_hp * 0.4)
			Effect.ring(p.global_position, _col("exterminator"), 40.0, 0.5)
			Game.float_text(p.global_position + Vector2(0, -52), "ONLINE", _col("exterminator"))
	if _has("endoskeleton"):
		if not endo and p.hp < p.max_hp * 0.25:
			endo = true
			Effect.burst(p.global_position, Color(0.9, 0.3, 0.2), 30.0)
			Game.float_text(p.global_position + Vector2(0, -52), "ENDOSKELETON", _col("exterminator"))
		elif endo and p.hp > p.max_hp * 0.5:
			endo = false
	else:
		endo = false
	if turret_t > 0.0:
		_turret_fire(delta)
	if annihilate_t > 0.0:
		annihilate_t -= delta
		if annihilate_t <= 0.0:
			p.set_sprite_scale(1.0)
