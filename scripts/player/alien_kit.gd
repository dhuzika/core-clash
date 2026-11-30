class_name AlienKit
extends ClassKit
## Everything only the Alien has, kept out of player.gd:
##   Reptilian: scales, regeneration, tail sweep, ambush, frenzy; Primal Roar / Savage Pounce / Titan Form
##   Grey:      psi barrier, mind reading, phase shift, feedback, mind shatter; Mind Control / Psychic Storm / Mothership
##   Cephalid:  eight arms, ink jet, toxins, camouflage, grip; Ink Storm / Kraken's Grasp / Leviathan
##   weapon-tree passives for Bio-Claws / Plasma Glaive / Plasma Blaster / Psi Focus / Tendril Lash / Carapace

# reptilian
var _tail_cd := 0.0
var _shed_cd := 0.0
var _frenzy: Array = []        # Game.time each Blood Frenzy stack ends
var roar_t := 0.0
var titan_t := 0.0
# grey
var _barrier := 0.0
var _barrier_t := 0.0
var _phase_cd := 0.0
var _astral_cd := 0.0
var _untouchable_t := 0.0
var storm_t := 0.0
var _storm_at := Vector2.ZERO
var _storm_tick := 0.0
var _storm_first := true
var ship_t := 0.0
var _ship_pos := Vector2.ZERO
var _ship_tick := 0.0
var _controlled: Array = []    # mind-controlled copies (Ally)
# cephalid
var _ink_cd := 0.0
var _ink_fast_t := 0.0
var camo_t := 0.0             # Ink Storm camouflage
var _regrow_cd := 0.0
var _hearts_cd := 0.0
var levi_t := 0.0
var _levi_tick := 0.0

const LEVI_R := 92.0


func _ready() -> void:
	p = get_parent()


func _owns(id: String) -> bool:
	return p.skills_owned.has(id)


func _wc() -> String:
	return p.weapon_class()


func _has(id: String) -> bool:
	return p.has_milestone(id)


func _poisoned(e: Creature) -> bool:
	return is_instance_valid(e) and float(e.get("_poison_t")) > 0.0


func _base_hp() -> float:
	return 100.0 + 14.0 * (p.level - 1)


# ================================================================ stat hooks
func damage_mult() -> float:
	var m := 1.0
	if roar_t > 0.0:
		m *= 1.4
	if titan_t > 0.0:
		m *= 1.6
	if _has("apex") and p.hp < p.max_hp * 0.5:
		m *= 1.25
	return m


func class_mult(cls: String, skill: bool) -> float:
	var m := 1.0
	if skill and cls == "psi" and _owns("ps_focus"):
		m *= 1.15
	if skill and _has("clear_mind") and p.hp >= p.max_hp * 0.7:
		m *= 1.15
	return m


func target_mult(e: Creature) -> float:
	var m := 1.0
	if not is_instance_valid(e):
		return m
	if _has("predator") and e.hp < e.max_hp * 0.5:
		m *= 1.2
	if _wc() == "claws" and _owns("cl_bloodscent") and _poisoned(e):
		m *= 1.2
	if _has("dominate") and (e.has_status("stun") or e.has_status("root") or e.has_status("slow")):
		m *= 1.3
	if _has("squeeze") and (e.has_status("stun") or e.has_status("root")):
		m *= 1.25
	return m


func basic_mult(_t: Creature) -> float:
	var m := 1.0
	if _has("ambush") and p._since_combat >= 3.0:
		m *= 1.8
	if _has("camouflage") and p._still_t >= 2.0:
		m *= 1.5
	if _has("telekinesis"):
		m *= 1.1
	return m


func atk_speed_mult() -> float:
	var m := 1.0
	if _wc() == "claws" and _owns("cl_savage"):
		m *= 1.12
	if _wc() == "blaster" and _owns("bl_rapid"):
		m *= 1.12
	_frenzy = _frenzy.filter(func(t): return t > Game.time)
	m *= 1.0 + 0.08 * _frenzy.size()
	return m


func melee_reach_bonus() -> float:
	var r := 0.0
	if _wc() == "glaive" and _owns("gl_reach"):
		r += 14.0
	if _wc() == "lash" and _owns("la_reach"):
		r += 20.0
	return r


func max_hp_bonus() -> float:
	var b := 0.0
	if _has("thick_hide"):
		b += _base_hp() * 0.1
	if _has("deep_pressure"):
		b += _base_hp() * 0.12
	if _wc() == "psi" and _owns("ps_shield"):
		b += _base_hp() * 0.1
	return b


func defense_bonus() -> float:
	var t := 0.0
	if _has("hardened_scales"):
		t += 5.0
	if p.holds_class("carapace") and _owns("ca_thick"):
		t += 5.0
	return t


func dodge_bonus() -> float:
	var t := 0.0
	if _has("mind_reading"):
		t += 0.12
	if _has("camouflage") and p._still_t >= 2.0:
		t += 0.25
	if camo_t > 0.0:
		t += 0.5
	return t


func speed_mult() -> float:
	var m := 1.0
	if _has("levitation"):
		m *= 1.1
	if _has("apex") and p.hp < p.max_hp * 0.5:
		m *= 1.15
	if _ink_fast_t > 0.0:
		m *= 1.3
	return m


func trap_immune() -> bool:
	return _has("levitation")


func cd_mult() -> float:
	return 0.85 if _has("ancient_mind") else 1.0


func dot_mult() -> float:
	return 2.0 if _has("venom_master") else 1.0


func basic_pierce() -> bool:
	return _wc() == "blaster" and _owns("bl_pierce")


func status_mult(n: String) -> float:
	if (n == "stun" or n == "root") and titan_t > 0.0:
		return 0.0
	return 1.0


func adjust_skill(_id: String, d: Dictionary) -> Dictionary:
	return d


func on_skill_cast(id: String, _aim: Vector2) -> void:
	if _has("echo_mind") and randf() < 0.2:
		var i: int = p.loadout.find(id)
		if i >= 0:
			p.cooldowns[i] = 0.0
			Game.float_text(p.global_position + Vector2(0, -46), "Echo!", Orders.ORDERS.grey.color)


# ================================================================ hits
func on_basic_hit(t: Creature, _crit: bool) -> void:
	if not is_instance_valid(t):
		return
	var cls := _wc()
	var ambushing: bool = _has("ambush") and p._since_combat >= 3.0
	if ambushing and not t.dead:
		t.add_status("stun", 0.8)
		Game.float_text(t.global_position + Vector2(0, -44), "Ambush!", Orders.ORDERS.reptilian.color)
	if not t.dead and (_has("venom_fangs") or _has("neurotoxin_suckers") or (cls == "lash" and _owns("la_venom"))):
		t.poison(p.attack_damage() * 0.3 + 1.5, 4.0)
	if not t.dead and cls == "glaive" and _owns("gl_burn"):
		t.poison(p.attack_damage() * 0.25 + 1.0, 3.0)
	if not t.dead and _has("crushing_jaws") and randf() < 0.25:
		t.add_status("sunder", 3.0)
	if not t.dead and _has("crushing_grip") and randf() < 0.15:
		t.add_status("root", 1.0)
	if not t.dead and _has("telekinesis"):
		t.force_move((t.global_position - p.global_position).normalized() * 160.0, 0.12)
	if _has("regrow_limb") and _regrow_cd <= 0.0 and _poisoned(t):
		_regrow_cd = 1.0
		p.heal_quiet(p.max_hp * 0.02)
	# Tail Sweep: every 6s a basic attack also sweeps all around
	if _has("tail_sweep") and _tail_cd <= 0.0:
		_tail_cd = 6.0
		Effect.ring(p.global_position, Orders.ORDERS.reptilian.color, 58.0, 0.25)
		for e in Skills.in_circle(p.global_position, 58.0, p.team):
			if e != t:
				Skills.hit(p, e, 0.8, {"class": "", "knock": 200.0}, false)
	# Titan Form: basic attacks hit everything in front of you
	if titan_t > 0.0:
		var dir: Vector2 = (t.global_position - p.global_position).normalized()
		for e in Skills.in_arc(p.global_position, dir, 80.0, 70.0, p.team):
			if e != t:
				Skills.hit(p, e, 1.0, {"class": ""}, false)
	# Eight Arms: another enemy near the target takes 50% (Arms Everywhere: up to 3)
	if _has("eight_arms"):
		var n := 3 if _has("arms_everywhere") else 1
		var near := Skills.in_circle(t.global_position, 70.0, p.team).filter(func(e): return e != t)
		near.sort_custom(func(a, b): return a.global_position.distance_squared_to(t.global_position) < b.global_position.distance_squared_to(t.global_position))
		for k in mini(n, near.size()):
			Effect.lane(p.global_position, (near[k].global_position - p.global_position).normalized(), p.global_position.distance_to(near[k].global_position), 3.0, Orders.ORDERS.cephalid.color)
			Skills.hit(p, near[k], 0.5, {"class": ""}, false)
	if ambushing:
		p._since_combat = 0.0


func on_kill(e: Enemy) -> void:
	if _has("blood_frenzy"):
		_frenzy.append(Game.time + 6.0)
		if _frenzy.size() > 5:
			_frenzy.sort()
			_frenzy.pop_front()
	if _has("mind_shatter") and is_instance_valid(e):
		var at := e.global_position
		var dmg := p.attack_damage() * 1.5
		Effect.burst(at, Orders.ORDERS.grey.color, 60.0)
		for o in Skills.in_circle(at, 60.0, p.team):
			if o != e:
				o.take_damage(dmg, p)


# ================================================================ taking damage
func filter_damage(amount: float, attacker: Creature, melee: bool) -> float:
	if amount <= 0.0:
		return amount
	if _untouchable_t > 0.0:
		return 0.0
	if p.stances.has("harden"):
		p.gain_weapon_xp("carapace", amount * 0.6)
		amount *= 0.4
	if p.stances.has("chitin_fortress"):
		amount *= 0.5
		if melee and is_instance_valid(attacker):
			attacker.take_damage(amount * 0.3, p)
	if roar_t > 0.0:
		amount *= 0.75
	if titan_t > 0.0:
		amount *= 0.5
	if levi_t > 0.0:
		amount *= 0.6
	if _has("deep_pressure"):
		amount *= 0.9
	if _has("thick_hide") and not melee:
		amount *= 0.85
	if _wc() == "psi" and _owns("ps_shield"):
		amount *= 0.92
	# Phase Shift: blink away instead of getting hit
	if _has("phase_shift") and _phase_cd <= 0.0 and is_instance_valid(attacker):
		var away := (p.global_position - attacker.global_position).normalized()
		var land := p.global_position + away * 96.0
		if Game.world.is_walkable_static(Game.world.world_to_cell(land)):
			_phase_cd = 10.0
			Effect.burst(p.global_position, Orders.ORDERS.grey.color, 18.0)
			p.global_position = land
			Effect.burst(land, Orders.ORDERS.grey.color, 18.0)
			Game.float_text(land + Vector2(0, -44), "Phase Shift!", Orders.ORDERS.grey.color)
			return 0.0
	if _has("psychic_feedback") and is_instance_valid(attacker) and attacker != p:
		attacker.take_damage(amount * 0.2, p)
	if _has("chromatophores") and is_instance_valid(attacker) and randf() < 0.15:
		attacker.add_status("weaken", 3.0)
	if p.holds_class("carapace") and _owns("ca_spines") and melee and is_instance_valid(attacker):
		attacker.take_damage(amount * 0.15, p)
	# Psi Barrier soaks what's left
	if _barrier > 0.0:
		var soak := minf(_barrier, amount)
		_barrier -= soak
		amount -= soak
		if _barrier <= 0.0:
			Game.float_text(p.global_position + Vector2(0, -44), "barrier broken", Orders.ORDERS.grey.color)
	return amount


func prevent_death() -> bool:
	if _has("three_hearts") and _hearts_cd <= 0.0:
		_hearts_cd = 60.0
		Game.float_text(p.global_position + Vector2(0, -52), "Three Hearts!", Orders.ORDERS.cephalid.color)
		call_deferred("_heal_pct", 0.3)
		return true
	if _has("astral_projection") and _astral_cd <= 0.0:
		_astral_cd = 90.0
		_untouchable_t = 2.0
		Game.float_text(p.global_position + Vector2(0, -52), "Astral Projection!", Orders.ORDERS.grey.color)
		return true
	return false


func _heal_pct(k: float) -> void:
	if is_instance_valid(p) and not p.dead:
		p.heal(p.max_hp * k)


func after_damaged() -> void:
	if _has("shed_skin") and _shed_cd <= 0.0 and p.hp < p.max_hp * 0.3:
		_shed_cd = 60.0
		for s in ["stun", "root", "slow"]:
			p.status.erase(s)
		p._poison_t = 0.0
		p.heal(p.max_hp * 0.2)
		Effect.ring(p.global_position, Orders.ORDERS.reptilian.color, 40.0, 0.5)
		Game.float_text(p.global_position + Vector2(0, -52), "Shed Skin!", Orders.ORDERS.reptilian.color)
	if _has("ink_jet") and _ink_cd <= 0.0 and p.hp < p.max_hp * 0.5:
		_ink_cd = 20.0
		_ink_fast_t = 3.0
		_ink_burst(80.0, 3.0)


func _ink_burst(r: float, t: float) -> void:
	Effect.burst(p.global_position, Color(0.12, 0.08, 0.16), r)
	for e in Skills.in_circle(p.global_position, r, p.team):
		e.add_status("slow", t)
		e.add_status("weaken", t)


# ================================================================ ultimates
func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var at := p.global_position + (m - p.global_position).limit_length(320.0)
	match id:
		"primal_roar":
			roar_t = 8.0
			Effect.ring(p.global_position, Orders.ORDERS.reptilian.color, 120.0, 0.5)
			for e in Skills.in_circle(p.global_position, 120.0, p.team):
				e.add_status("stun", 1.5)
		"savage_pounce":
			var land := p.global_position + (m - p.global_position).limit_length(192.0)
			var tries := 0
			while not Game.world.is_walkable_static(Game.world.world_to_cell(land)) and tries < 12:
				land -= dir * 14.0
				tries += 1
			Effect.burst(p.global_position, Orders.ORDERS.reptilian.color, 20.0)
			p.global_position = land
			Effect.ring(land, Orders.ORDERS.reptilian.color, 80.0, 0.4)
			var n := 0
			for e in Skills.in_circle(land, 80.0, p.team):
				Skills.hit(p, e, 5.0, {"class": "", "stun": 1.0})
				n += 1
			if n > 0:
				p.heal(p.max_hp * 0.05 * n)
		"titan_form":
			titan_t = 12.0
			p.set_sprite_scale(1.6)
			for s in ["stun", "root"]:
				p.status.erase(s)
		"mind_control":
			return _mind_control(m)
		"psychic_storm":
			storm_t = 6.0
			_storm_at = at
			_storm_tick = 0.0
			_storm_first = true
		"mothership":
			ship_t = 8.0
			_ship_pos = at
			_ship_tick = 0.0
		"ink_storm":
			_ink_burst(160.0, 5.0)
			camo_t = 5.0
		"kraken_grasp":
			Effect.telegraph(at, Orders.ORDERS.cephalid.color, 130.0, 0.5)
			var me := p
			var dmg := p.attack_damage() * 4.0
			get_tree().create_timer(0.5).timeout.connect(func():
				if not is_instance_valid(me):
					return
				Effect.burst(at, Orders.ORDERS.cephalid.color, 130.0)
				for e in Skills.in_circle(at, 130.0, me.team):
					e.global_position = e.global_position.lerp(at, 0.7)
					e.take_damage(dmg, me)
					if is_instance_valid(e) and not e.dead:
						e.add_status("root", 3.0))
		"leviathan":
			levi_t = 12.0
			_levi_tick = 0.0
			p.set_sprite_scale(1.5)
		_:
			return false
	return true


func _mind_control(m: Vector2) -> bool:
	var best: Enemy = null
	var bd := 220.0
	for e in p.get_tree().get_nodes_in_group("enemies"):
		if e.dead or e.disguised or e.team == p.team or e.def.get("traits", {}).has("boss"):
			continue
		var d: float = e.global_position.distance_to(m)
		if d < bd:
			bd = d
			best = e
	if best == null:
		p.msg("No mind to take over near the mouse.", Orders.ORDERS.grey.color)
		return false
	var ranged := false
	for a in best.def.get("attacks", []):
		if String(a.get("type", "")) in ["shoot", "spray", "aoe_target"]:
			ranged = true
	var custom := {
		"name": "Controlled " + String(best.display_name), "sheet": String(best.def.get("sheet", best.kind)),
		"hp_abs": best.hp, "dmg_abs": Monsters.dmg_at(best.def, best.level),
		"speed": clampf(float(best.def.get("speed", 100.0)), 95.0, 150.0), "scale": minf(float(best.def.get("scale", 1.0)), 2.2),
		"range": 190.0 if ranged else 0.0, "radius": minf(best.radius, 18.0), "tint": [0.75, 0.75, 1.0],
	}
	var a := Ally.new()
	a.kind = "undead"
	a.custom_def = custom
	a.owner_player = p
	a.life = 15.0
	a.position = best.global_position + Vector2(18, 0)
	Game.world.ysort.add_child(a)
	_controlled.append(a)
	best.add_status("stun", 6.0)
	Effect.ring(best.global_position, Orders.ORDERS.grey.color, 30.0, 0.6)
	Game.float_text(best.global_position + Vector2(0, -48), "mind taken!", Orders.ORDERS.grey.color)
	return true


func active_buffs() -> Array:
	var out := []
	if roar_t > 0.0:
		out.append(["skill:primal_roar", "Primal Roar: +40% damage, 25% less damage taken", roar_t])
	if titan_t > 0.0:
		out.append(["skill:titan_form", "Titan Form: +60% damage, 50% less damage taken, unstoppable, cleaving hits", titan_t])
	if storm_t > 0.0:
		out.append(["skill:psychic_storm", "Psychic Storm raging at the target area", storm_t])
	if ship_t > 0.0:
		out.append(["skill:mothership", "Mothership: the abduction beam hunts your enemies", ship_t])
	if camo_t > 0.0:
		out.append(["skill:ink_storm", "Camouflaged: +50% dodge", camo_t])
	if levi_t > 0.0:
		out.append(["skill:leviathan", "Leviathan: tentacles strike all around you, 40% less damage taken", levi_t])
	if _barrier > 0.0:
		out.append(["skill:passive_psi", "Psi Barrier: absorbs %d damage" % int(_barrier), _barrier_t])
	return out


# ================================================================ per frame
func _process(delta: float) -> void:
	if p == null or p.dead:
		return
	for v in ["_tail_cd", "_shed_cd", "_phase_cd", "_astral_cd", "_untouchable_t", "_ink_cd", "_ink_fast_t", "camo_t", "_regrow_cd", "_hearts_cd", "roar_t"]:
		set(v, maxf(0.0, float(get(v)) - delta))
	# regeneration
	if _has("cold_regen"):
		var k := 0.0
		if p._since_combat >= 3.0:
			k = 0.03
		elif _has("regrowth"):
			k = 0.015
		if k > 0.0 and p.hp < p.max_hp:
			p.heal_quiet(p.max_hp * k * delta)
	# psi barrier refresh
	if _has("psi_barrier"):
		_barrier_t -= delta
		if _barrier_t <= 0.0:
			_barrier_t = 15.0
			_barrier = p.max_hp * 0.1
	if titan_t > 0.0:
		titan_t -= delta
		if titan_t <= 0.0:
			p.set_sprite_scale(1.0)
	if levi_t > 0.0:
		levi_t -= delta
		_levi_tick -= delta
		if _levi_tick <= 0.0:
			_levi_tick = 0.5
			var hits := 0
			for e in Skills.in_circle(p.global_position, LEVI_R, p.team):
				Skills.hit(p, e, 0.6, {"class": "", "poison": 3.0}, false)
				hits += 1
			if hits > 0:
				Effect.ring(p.global_position, Orders.ORDERS.cephalid.color, LEVI_R, 0.25)
				p.heal_quiet(p.max_hp * 0.03 * mini(hits, 3))
		if levi_t <= 0.0:
			p.set_sprite_scale(1.0)
	if storm_t > 0.0:
		storm_t -= delta
		_storm_tick -= delta
		if _storm_tick <= 0.0:
			_storm_tick = 0.5
			Effect.ring(_storm_at, Orders.ORDERS.grey.color, 110.0, 0.3)
			for e in Skills.in_circle(_storm_at, 110.0, p.team):
				Skills.hit(p, e, 0.7, {"class": "", "slow": 1.0, "stun": 1.2} if _storm_first else {"class": "", "slow": 1.0})
			_storm_first = false
	if ship_t > 0.0:
		_ship_beam(delta)
	_controlled = _controlled.filter(func(a): return is_instance_valid(a) and not a.dead)


func _ship_beam(delta: float) -> void:
	ship_t -= delta
	# the beam drifts toward the nearest enemy around you
	var target: Creature = null
	var bd := 360.0
	for e in Skills.in_circle(p.global_position, 360.0, p.team):
		var d: float = e.global_position.distance_to(_ship_pos)
		if d < bd:
			bd = d
			target = e
	if target != null:
		_ship_pos = _ship_pos.move_toward(target.global_position, 220.0 * delta)
	_ship_tick -= delta
	if _ship_tick <= 0.0:
		_ship_tick = 0.4
		Effect.ring(_ship_pos, Color(0.7, 1.0, 0.8), 44.0, 0.3)
		for e in Skills.in_circle(_ship_pos, 44.0, p.team):
			Skills.hit(p, e, 0.9, {"class": "", "stun": 0.5})
	if ship_t <= 0.0:   # abduct the weakest one under the beam
		var weakest: Creature = null
		for e in Skills.in_circle(_ship_pos, 70.0, p.team):
			if weakest == null or e.hp / e.max_hp < weakest.hp / weakest.max_hp:
				weakest = e
		if weakest is Enemy and not weakest.def.get("traits", {}).has("boss") and weakest.hp < weakest.max_hp * 0.4:
			Effect.burst(weakest.global_position, Color(0.7, 1.0, 0.8), 30.0)
			Game.float_text(weakest.global_position + Vector2(0, -48), "ABDUCTED!", Color(0.7, 1.0, 0.8))
			weakest.take_damage(weakest.hp + 9999.0, p)
