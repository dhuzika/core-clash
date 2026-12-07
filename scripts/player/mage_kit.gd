class_name MageKit
extends ClassKit
## Everything only the Mage has, kept out of player.gd:
##   Necromancer: unlimited souls, the R spends them to raise your strongest kills, curses
##   Elemental Mage: attunement, overload, the element-based ultimates (fire / water / air)
##   Chronomancer: haste, echo, rewind history, time bubble, time stop
##   weapon-tree passives for staff / wand / scepter / ritual dagger / rune stones / tome

## Areas where time runs slower for everyone except one team (bubble, time stop).
## Each: {"pos", "r", "team", "k" (speed factor), "until" (Game.time)}
static var fields: Array = []

# necromancer
var souls := 0                   # no limit, never fade (Soul Harvest); spent by the ultimate
var undead: Array = []
var best_kills: Array = []       # the strongest creature of each kind you killed, strongest first: {kind, def, level, elite, max_hp, sheet, radius, score}
const RAISE_COST := 20           # souls the R spends to raise your first undead ...
const RAISE_COST_STEP := 10      # ... and this many more for each undead already walking with you
var _bone_cd := 0.0
var _grave_cd := 0.0
# elemental
var _casts := 0
var _overload_t := 0.0
var _recent: Dictionary = {}     # skill id -> Game.time it was used (Resonance)
var _eshield_t := 20.0
var phoenix_t := 0.0
var _phoenix_used := false
var _trail_cd := 0.0
var _burn_cd := 0.0
var storm_t := 0.0
var _storm_cd := 0.0
var hurricane_t := 0.0
var _hurr_cd := 0.0
# chronomancer
var haste_t := 0.0
var gust_t := 0.0   # Wind Blades: +250% speed
var _echoing := false
var _hist: Array = []            # [time, position, hp], last few seconds (Rewind)
var _hist_t := 0.0
var _since_hit := 0.0
var _stasis_t := 0.0
var _stasis_cd := 0.0
# weapons
var _scepter_hits := 0


func _ready() -> void:
	p = get_parent()


func _owns(id: String) -> bool:
	return p.skills_owned.has(id)


func _wc() -> String:
	return p.weapon_class()


# ================================================================ stat hooks
func damage_mult() -> float:
	var m := 1.0
	var cls := _wc()
	if (cls == "staff" and _owns("st_power")) or (cls == "scepter" and _owns("sc_edge")) or (cls == "runes" and _owns("rn_power")):
		m *= 1.15
	if cls == "ritual" and _owns("rd_blood") and p.hp < p.max_hp * 0.5:
		m *= 1.2
	if p.stances.has("blood_pact"):
		m *= 1.3
	if p.has_milestone("soul_siphon"):
		m *= 1.0 + minf(0.2, 0.02 * undead_alive())
	return m


func class_mult(cls: String, skill: bool) -> float:
	if not skill:
		return 1.0
	var m := 1.0
	if p.has_milestone("soul_harvest"):
		m *= 1.0 + 0.02 * mini(souls, 10)
	if cls == "staff" and _owns("st_focus") and p._still_t >= 1.0:
		m *= 1.25
	if p.has_tome() and _owns("tm_scholar"):
		m *= 1.1
	if p.stances.has("arcane_surge"):
		m *= 1.15
	if p.has_milestone("elemental_mastery"):
		m *= 1.15
	if _overload_t > 0.0:
		m *= 1.5
	if p.has_milestone("resonance"):
		var n := 0
		for id in _recent:
			if Game.time - float(_recent[id]) < 6.0:
				n += 1
		m *= 1.0 + 0.08 * clampi(n - 1, 0, 3)
	return m


func target_mult(e: Creature) -> float:
	var m := 1.0
	if p.has_milestone("decay") and (e.has_status("slow") or e.has_status("root") or e.has_status("stun") or e.has_status("timeslow") or e.has_status("frozen")):
		m *= 1.2
	if p.has_milestone("elemental_weakness") and e.has_status("elem_mark"):
		m *= 1.15
	return m


func atk_speed_mult() -> float:
	var m := 1.0
	var cls := _wc()
	if (cls == "wand" and _owns("wd_quick")) or (cls == "ritual" and _owns("rd_quick")):
		m *= 1.15
	if p.has_milestone("quickening"):
		m *= 1.15
	return m


func reach_bonus() -> float:
	var cls := _wc()
	return 40.0 if (cls == "staff" and _owns("st_reach")) or (cls == "runes" and _owns("rn_range")) else 0.0


func max_hp_bonus() -> float:
	return 20.0 if p.has_tome() and _owns("tm_wisdom") else 0.0


func defense_bonus() -> float:
	return 3.0 if _wc() == "scepter" and _owns("sc_ward") else 0.0


func cd_tick_mult() -> float:
	var m := 1.15 if p.has_milestone("borrowed_time") else 1.0
	if p.has_tome() and _owns("tm_regen"):
		m *= 1.1
	if p.has_milestone("mana_font"):
		m *= 1.1
	if p.stances.has("arcane_surge"):
		m *= 2.0
	return m


func cd_mult() -> float:
	var m := 1.0
	if p.has_tome() and _owns("tm_quick"):
		m *= 0.95
	if p.has_milestone("archmage"):
		m *= 0.85
	if p.has_milestone("quickening"):
		m *= 0.9
	if p.has_milestone("arcane_flow"):
		m *= 0.9
	return m


func dot_mult() -> float:
	return 1.5 if p.has_milestone("entropy") else 1.0


func basic_pierce() -> bool:
	return _wc() == "wand" and _owns("wd_pierce")


func crit_bonus() -> float:
	return 0.1 if _wc() == "wand" and _owns("wd_crit") else 0.0


func speed_mult() -> float:
	var m := 1.0
	if haste_t > 0.0:
		m *= 1.1
	if phoenix_t > 0.0:
		m *= 1.5
	if hurricane_t > 0.0:
		m *= 1.6
	if gust_t > 0.0:
		m *= 3.5
	return m


func trap_immune() -> bool:
	return phoenix_t > 0.0


func frozen() -> bool:
	return _stasis_t > 0.0


func adjust_skill(_id: String, d: Dictionary) -> Dictionary:
	if d.class == "staff" and _owns("st_wide"):
		for k in ["radius", "length", "width", "hit_r"]:
			if d.has(k):
				d[k] = float(d[k]) * 1.2
	if d.class == "runes" and _owns("rn_chill") and d.kind == "rain" and not d.has("slow"):
		d["slow"] = 1.0
	return d


# ================================================================ events
func on_skill_cast(id: String, aim: Vector2) -> void:
	if p.has_milestone("overload"):
		_casts += 1
		if _casts % (3 if p.has_milestone("cascade") else 5) == 0:
			_overload_t = 1.2
			Game.float_text(p.global_position + Vector2(0, -52), "Overload!", Orders.ORDERS.elemental.color)
	if p.has_milestone("haste"):
		haste_t = 3.0
	_recent[id] = Game.time
	var d: Dictionary = Skills.DEFS[id]
	if p.has_milestone("temporal_echo") and not _echoing and randf() < 0.2 and not d.get("move", false) \
			and not d.kind in ["stance", "barrier", "teleport", "rune_trap"]:
		get_tree().create_timer(0.5).timeout.connect(_echo.bind(id, aim))


func _echo(id: String, aim: Vector2) -> void:
	if p == null or p.dead:
		return
	_echoing = true
	Game.float_text(p.global_position + Vector2(0, -52), "Echo!", Orders.ORDERS.chronomancer.color)
	Skills.execute(p, id, aim)
	_echoing = false


func element() -> String:
	return p.element


func _element_effect(e: Creature, el: String) -> void:
	match el:
		"fire":
			e.poison(p.attack_damage() * 0.3 + 1.0, 3.0)
		"water":
			e.add_status("slow", 1.5)
		"air":
			e.add_status("stun", 0.4)
	e.add_status("elem_mark", 4.0)


func on_skill_hit(e: Creature, _d: Dictionary) -> void:
	if p.has_milestone("elemental_attunement") and randf() < 0.25:
		var el := element()
		if el == "":
			el = Orders.ELEMENTS[randi() % 3]
		_element_effect(e, el)


func on_basic_hit(t: Creature, _crit: bool) -> void:
	if not is_instance_valid(t) or t.dead:
		return
	var cls := _wc()
	var ad := p.attack_damage()
	if p.has_milestone("soul_harvest"):   # Life Drain is part of Soul Harvest now
		p.heal_quiet(ad * 0.05)
	if cls == "ritual" and _owns("rd_drain"):
		p.heal_quiet(ad * 0.05)
	if p.has_milestone("curse_weakness"):
		t.add_status("weaken", 4.0)
	elif cls == "ritual" and _owns("rd_curse"):
		t.add_status("weaken", 2.0)
	if p.has_milestone("slow_touch"):
		t.add_status("slow", 1.0)
	if cls == "wand" and _owns("wd_mana"):
		_shave_cooldowns(0.2)
	if cls == "scepter" and _owns("sc_charge"):
		_shave_cooldowns(0.3)
	if cls == "scepter" and _owns("sc_surge"):
		_scepter_hits += 1
		if _scepter_hits % 4 == 0:
			Effect.ring(t.global_position, Skills.CLASS_COLORS.scepter, 44.0, 0.3)
			for e in Skills.in_circle(t.global_position, 44.0, p.team):
				Skills.hit(p, e, 0.6, {"class": "scepter"})
	if p.has_milestone("storm_heart") and randf() < 0.15 and is_instance_valid(t) and not t.dead:
		var el := element() if element() != "" else "fire"
		var col: Color = Orders.ELEMENT_COLORS[el]
		var d := {"class": "", "mult": 1.0, "speed": 520.0, "range": 300.0, "style": "orb"}
		match el:
			"fire": d["bleed"] = 3.0
			"water": d["slow"] = 1.5
			"air": d["stun"] = 0.4
		Skills.fire_shot(p, d, (t.global_position - p.global_position).normalized(), col, p.global_position, 0, [])


func on_kill(e: Enemy) -> void:
	if p.has_milestone("soul_harvest"):
		souls += 1
	_remember_kill(e)
	if p.has_milestone("accelerate"):
		for i in p.cooldowns.size():
			p.cooldowns[i] = maxf(0.0, p.cooldowns[i] - 2.0)
	if p.has_milestone("plague") and e.has_status("weaken"):
		Effect.burst(e.global_position, Color(0.5, 0.8, 0.3), 50.0)
		for o in Skills.in_circle(e.global_position, 70.0, p.team):
			o.add_status("weaken", 4.0)
			o.poison(p.attack_damage() * 0.3 + 2.0, 4.0)


static func kill_score(mdef: Dictionary, lvl: int, mhp: float) -> float:
	## How strong a creature was: its health x its damage.
	return mhp * maxf(1.0, Monsters.dmg_at(mdef, lvl))


func _remember_kill(e: Enemy) -> void:
	## Keep the strongest kills (one entry per kind: the strongest of that kind).
	if not is_instance_valid(e) or e.spawned_by_monster:
		return
	var rec := {"kind": e.kind, "def": e.def, "level": e.level, "elite": e.elite, "max_hp": e.max_hp, "radius": e.radius,
		"sheet": e.sprite.texture.resource_path.get_file().get_basename() if e.sprite and e.sprite.texture else e.kind,
		"score": kill_score(e.def, e.level, e.max_hp)}
	for i in best_kills.size():
		if best_kills[i].kind == e.kind:
			if float(best_kills[i].score) >= float(rec.score):
				return
			best_kills.remove_at(i)
			break
	best_kills.append(rec)
	best_kills.sort_custom(func(a, b): return float(a.score) > float(b.score))


func _raisable() -> Array:
	## Your strongest kills that aren't walking with you already (each creature only once at a time).
	var risen := {}
	for u in undead:
		if is_instance_valid(u) and not u.dead:
			risen[String(u.get_meta("raised_kind", ""))] = true
	return best_kills.filter(func(r): return not risen.has(String(r.kind)))


func _raise_record(rec: Dictionary, power: float, at: Vector2) -> void:
	_raise(String(rec.kind), rec.def, int(rec.level), at, float(rec.max_hp), bool(rec.elite), String(rec.sheet), float(rec.radius), power)


func filter_damage(amount: float, _attacker: Creature, melee: bool) -> float:
	if amount <= 0.0:
		return amount
	if _stasis_t > 0.0:
		return 0.0
	if phoenix_t > 0.0 and melee:
		Game.float_text(p.global_position + Vector2(0, -40), "out of reach", Color(1, 0.7, 0.4))
		return 0.0
	if p.has_milestone("foresight") and _since_hit >= 4.0:
		_since_hit = 0.0
		Game.float_text(p.global_position + Vector2(0, -40), "foreseen!", Orders.ORDERS.chronomancer.color)
		return 0.0
	_since_hit = 0.0
	if p.has_milestone("time_slip") and amount > p.max_hp * 0.15 and randf() < 0.2:
		Game.float_text(p.global_position + Vector2(0, -44), "Time Slip!", Orders.ORDERS.chronomancer.color)
		return 0.0
	if p.has_milestone("elemental_ward") and p.hp >= p.max_hp * 0.7:
		amount *= 0.85
	if p.has_milestone("unholy_bond"):
		var best: Ally = null
		var bd := 200.0
		for u in undead:
			if is_instance_valid(u) and not u.dead and u.global_position.distance_to(p.global_position) < bd:
				bd = u.global_position.distance_to(p.global_position)
				best = u
		if best != null:
			var share := amount * 0.3
			best.take_damage(share, null)
			amount -= share
	return amount


func prevent_death() -> bool:
	if phoenix_t > 0.0 and not _phoenix_used:
		_phoenix_used = true
		call_deferred("_phoenix_rise")
		return true
	if p.has_milestone("stasis") and _stasis_cd <= 0.0:
		_start_stasis()
		return true
	if p.has_milestone("grave_pact") and _grave_cd <= 0.0:
		_grave_cd = 60.0
		Game.float_text(p.global_position + Vector2(0, -52), "Grave Pact!", Orders.ORDERS.necromancer.color)
		return true
	return false


func _phoenix_rise() -> void:
	p.hp = maxf(p.hp, p.max_hp * 0.5)
	Effect.burst(p.global_position, Color(1, 0.6, 0.2), 70.0)
	Game.float_text(p.global_position + Vector2(0, -56), "REBORN!", Color(1, 0.6, 0.2))
	for e in Skills.in_circle(p.global_position, 90.0, p.team):
		Skills.hit(p, e, 2.0, {"class": "", "bleed": 4.0})


func after_damaged() -> void:
	if p.has_milestone("stasis") and _stasis_cd <= 0.0 and p.hp < p.max_hp * 0.2:
		_start_stasis()
	if p.has_milestone("bone_armor") and _bone_cd <= 0.0 and souls >= 10 and p.hp < p.max_hp * 0.5:
		_bone_cd = 20.0
		p.barrier = maxf(p.barrier, p.max_hp * 0.2)
		Effect.ring(p.global_position, Color(0.9, 0.9, 0.8), 26.0, 0.5)
		Game.float_text(p.global_position + Vector2(0, -52), "Bone Armor!", Orders.ORDERS.necromancer.color)


func _start_stasis() -> void:
	_stasis_cd = 90.0
	_stasis_t = 2.0
	p.stop()
	p.target = null
	p.heal(p.max_hp * 0.15)
	Effect.ring(p.global_position, Orders.ORDERS.chronomancer.color, 30.0, 0.6)
	Game.float_text(p.global_position + Vector2(0, -52), "STASIS!", Orders.ORDERS.chronomancer.color)


# ================================================================ necromancer: the undead
# No limit on how many undead you have: every cast adds one more.
func raise_cost() -> int:
	## Souls the next raise costs: 20 for your first undead, 10 more for each one already walking with you.
	return RAISE_COST + RAISE_COST_STEP * undead_alive()


func undead_alive() -> int:
	undead = undead.filter(func(u): return is_instance_valid(u) and not u.dead)
	return undead.size()


func _raise(kind: String, mdef: Dictionary, lvl: int, at: Vector2, mhp: float, elite: bool, sheet: String, rad: float, power: float = 1.0) -> void:
	if p == null or not is_instance_valid(p) or p.dead or Game.world == null:
		return
	var ranged := false
	for a in mdef.get("attacks", []):
		if String(a.get("type", "")) in ["shoot", "spray", "aoe_target"]:
			ranged = true
	var custom := {
		"name": "Undead " + String(mdef.get("name", kind)), "sheet": sheet, "undead": true,
		# rises at the level it had when you killed it, with that level's health and damage
		"hp_abs": mhp * power, "dmg_abs": Monsters.dmg_at(mdef, lvl) * power,
		"speed": clampf(float(mdef.get("speed", 100.0)), 95.0, 150.0), "scale": minf(float(mdef.get("scale", 1.0)) * (1.2 if elite else 1.0), 2.2),
		"range": 190.0 if ranged else 0.0, "radius": minf(rad, 18.0), "tint": [0.55, 1.0, 0.65],
	}
	var a := Ally.new()
	a.kind = "undead"
	a.level = lvl
	a.custom_def = custom
	a.owner_player = p
	a.permanent = true
	a.position = at
	a.on_expire = _corpse_explode
	a.set_meta("raised_kind", kind)
	Game.world.ysort.add_child(a)
	undead.append(a)
	Game.float_text(at + Vector2(0, -40), "rises!", Orders.ORDERS.necromancer.color)
	Effect.burst(at, Color(0.4, 1.0, 0.5), 26.0)


func _corpse_explode(at: Vector2) -> void:
	if p == null or not is_instance_valid(p) or not p.has_milestone("corpse_explosion"):
		return
	Effect.burst(at, Color(0.5, 1.0, 0.4), 56.0)
	for e in Skills.in_circle(at, 60.0, p.team):
		Skills.hit(p, e, 1.6, {"class": ""})


# ================================================================ runes (Rune Trap)
static func place_rune(p: Player, at: Vector2, d: Dictionary) -> bool:
	## Anyone holding rune stones can place them (kept on the player, oldest goes first).
	var runes: Array = p.get_meta("runes", [])
	runes = runes.filter(func(r): return is_instance_valid(r))
	var cap := 5 if p.skills_owned.has("rn_mines") else 3
	while runes.size() >= cap:
		var old = runes.pop_front()
		old.queue_free()
	var r := RuneMine.new()
	r.position = at
	r.owner_p = p
	r.data = d
	Game.world.overlay.add_child(r)
	runes.append(r)
	p.set_meta("runes", runes)
	Effect.ring(at, Skills.CLASS_COLORS.runes, 20.0, 0.4)
	return true


func active_buffs() -> Array:
	var out := []
	if phoenix_t > 0.0:
		var txt := "Phoenix Form: melee and traps can't touch you, you burn what's near"
		if not _phoenix_used:
			txt += ", you rise again if you'd die"
		out.append(["skill:phoenix_form", txt, phoenix_t])
	if storm_t > 0.0:
		out.append(["skill:thunderstorm", "Thunderstorm: lightning strikes enemies around you", storm_t])
	if hurricane_t > 0.0:
		out.append(["skill:hurricane", "Eye of the Hurricane: very fast, enemies near you are thrown back", hurricane_t])
	return out


# ================================================================ ultimates
func _raise_ult(id: String, at: Vector2) -> bool:
	## Raise Dead / Lord of Bones / Army of the Dead: spend souls to raise your strongest kills.
	## No limit on how many undead you have, but a creature that already walks with you isn't raised again.
	if best_kills.is_empty():
		p.msg("You haven't killed anything worth raising yet.", Orders.ORDERS.necromancer.color)
		return false
	var pool := _raisable()
	if pool.is_empty():
		p.msg("Every creature you could raise already walks with you. Kill something new!", Orders.ORDERS.necromancer.color)
		return false
	var cost := raise_cost()
	if souls < cost:
		p.msg("Not enough souls: %d / %d (%d undead with you). Every kill gives one." % [souls, cost, undead_alive()], Orders.ORDERS.necromancer.color)
		return false
	var spot := at
	if not Game.world.is_walkable_static(Game.world.world_to_cell(spot)):
		spot = p.global_position + Vector2(28, 0)
	match id:
		"raise_dead":
			souls -= cost
			_raise_record(pool[0], 1.0, spot)
		"greater_raise_dead", "lord_of_bones":
			souls -= cost
			_raise_record(pool[0], 1.5, spot)
		"army_of_the_dead":
			# spends ALL your souls: the first rise at today's price, then each extra one costs a step more
			var left := souls - cost
			var n := undead_alive() + 1
			souls = 0
			_raise_record(pool[0], 2.0, spot)
			for k in range(1, pool.size()):
				var c := RAISE_COST + RAISE_COST_STEP * n
				if left < c:
					break
				left -= c
				n += 1
				var off := Vector2.from_angle(TAU * k / 6.0) * 40.0
				_raise_record(pool[k], 1.5, spot + off)
	return true


func ultimate(id: String, m: Vector2, dir: Vector2) -> bool:
	var at := p.global_position + (m - p.global_position).limit_length(320.0)
	if id in ["raise_dead", "greater_raise_dead", "lord_of_bones", "army_of_the_dead"]:
		return _raise_ult(id, p.global_position + (m - p.global_position).limit_length(120.0))
	match id:
		"fireball":
			var d := {"class": "", "mult": 6.0 * p.ult_power, "explode": 64.0, "bleed": 4.0, "speed": 640.0, "range": 420.0, "style": "orb", "hit_r": 15.0}
			Skills.fire_shot(p, d, dir, Color(1, 0.5, 0.15), p.global_position, 0, [])
		"meteor":
			Effect.telegraph(at, Color(1, 0.45, 0.15), 120.0, 1.0)
			get_tree().create_timer(1.0).timeout.connect(_meteor_land.bind(at))
		"phoenix_form":
			phoenix_t = 14.0
			_phoenix_used = false
			Effect.burst(p.global_position, Color(1, 0.55, 0.2), 60.0)
			Game.message("You burst into flames: PHOENIX FORM!", Color(1, 0.6, 0.25))
		"tidal_wave":
			var len := 280.0
			for k in 7:
				Effect.burst(p.global_position + dir * len * k / 6.0, Color(0.35, 0.6, 1.0), 30.0)
			Effect.lane(p.global_position, dir, len, 64.0, Color(0.35, 0.65, 1.0))
			for e in Skills.in_line(p.global_position, dir, len, 64.0, p.team):
				Skills.hit(p, e, 3.5 * p.ult_power, {"class": "", "slow": 6.0 * p.ult_power})
				if is_instance_valid(e) and not e.dead:
					e.force_move(dir * 320.0, 0.2)
		"maelstrom":
			var v := Vortex.new()
			v.position = at
			v.kit = self
			Game.world.overlay.add_child(v)
		"deluge":
			var r := 220.0
			Effect.ring(p.global_position, Color(0.35, 0.65, 1.0), r, 0.7)
			Effect.burst(p.global_position, Color(0.4, 0.7, 1.0), r * 0.7)
			for e in Skills.in_circle(p.global_position, r, p.team):
				Skills.hit(p, e, 7.0, {"class": "", "stun": 3.0})
				if is_instance_valid(e) and not e.dead:
					e.add_status("slow", 6.0)
			p.heal(p.max_hp * 0.4)
			Game.message("A great flood sweeps everything away!", Color(0.45, 0.7, 1.0))
		"wind_blades":
			var n_bl := 7 if p.ult_power >= 1.0 else 4   # mini: 4 blades
			for k in n_bl:
				var dd := dir.rotated(deg_to_rad(-35.0 + 70.0 * k / float(n_bl - 1)))
				var d := {"class": "", "mult": 1.8, "pierce": true, "pierce_armor": true, "speed": 600.0, "range": 300.0, "style": "orb", "hit_r": 8.0}
				Skills.fire_shot(p, d, dd, Color(0.8, 1.0, 0.9), p.global_position, 0, [])
			gust_t = 1.0   # +250% move speed for 1s
			Effect.burst(p.global_position, Color(0.8, 1.0, 0.9), 30.0)
		"thunderstorm":
			storm_t = 9.0
			_storm_cd = 0.0
			Game.message("Thunder rolls above you...", Color(0.85, 0.95, 1.0))
		"hurricane":
			hurricane_t = 12.0
			Effect.ring(p.global_position, Color(0.8, 1, 0.9), 140.0, 0.6)
			Game.message("You become the EYE OF THE HURRICANE!", Color(0.8, 1, 0.9))
		"rewind":
			_rewind()
		"time_bubble":
			var b := TimeBubble.new()
			b.position = p.global_position
			b.kit = self
			Game.world.overlay.add_child(b)
		"time_stop":
			_time_stop()
		_:
			return false
	return true


func _meteor_land(at: Vector2) -> void:
	if p == null or not is_instance_valid(p):
		return
	Effect.burst(at, Color(1, 0.5, 0.15), 100.0)
	Effect.ring(at, Color(1, 0.7, 0.3), 110.0, 0.5)
	for e in Skills.in_circle(at, 120.0, p.team):
		Skills.hit(p, e, 10.0, {"class": "", "stun": 1.5, "bleed": 4.0})
	Skills.hit_structures(p, at, 120.0, 4.0)


func _rewind() -> void:
	if _hist.is_empty():
		return
	var target: Array = _hist[0]
	for h in _hist:
		if Game.time - float(h[0]) >= 4.0:
			target = h
	var from := p.global_position
	Effect.burst(from, Orders.ORDERS.chronomancer.color, 24.0)
	p.global_position = target[1]
	p._last_cell = p.cell()
	p.stop()
	p.target = null
	p.hp = clampf(float(target[2]), 1.0, p.max_hp)   # exactly the health you had back then (more or less than now)
	for s in ["slow", "root", "stun"]:
		p.status.erase(s)
	Effect.burst(p.global_position, Orders.ORDERS.chronomancer.color, 30.0)
	if p.has_milestone("paradox"):
		for i in p.cooldowns.size():
			p.cooldowns[i] = 0.0
		Game.float_text(p.global_position + Vector2(0, -56), "Paradox!", Orders.ORDERS.chronomancer.color)


func _time_stop() -> void:
	var r := 900.0
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.dead or c.team == p.team or c.global_position.distance_to(p.global_position) > r:
			continue
		c.add_status("frozen", 4.0)
		c.stop()
	fields.append({"pos": p.global_position, "r": r, "team": p.team, "k": 0.0, "until": Game.time + 4.0})
	var fx := TimeStopFx.new()
	fx.kit = self
	Game.world.overlay.add_child(fx)
	Game.message("TIME STOPS.", Orders.ORDERS.chronomancer.color)


static func time_factor(pos: Vector2, team: String) -> float:
	## How fast time runs here for something of this team (1 = normal, 0 = stopped).
	if fields.is_empty():
		return 1.0
	var k := 1.0
	var now := Game.time
	var keep := []
	for f in fields:
		if now >= float(f.until):
			continue
		keep.append(f)
		if String(f.team) != team and pos.distance_to(f.pos) <= float(f.r):
			k = minf(k, float(f.k))
	fields = keep
	return k


# ================================================================ tick
func _process(delta: float) -> void:
	if p == null:
		return
	for t in ["_bone_cd", "_grave_cd", "_overload_t", "haste_t", "gust_t", "_stasis_cd", "_trail_cd", "_burn_cd"]:
		set(t, maxf(0.0, get(t) - delta))
	_since_hit += delta
	if p.dead:
		phoenix_t = 0.0
		storm_t = 0.0
		hurricane_t = 0.0
		_stasis_t = 0.0
		return
	# Rewind history
	_hist_t -= delta
	if _hist_t <= 0.0:
		_hist_t = 0.1
		_hist.append([Game.time, p.global_position, p.hp])
		while _hist.size() > 0 and Game.time - float(_hist[0][0]) > 4.6:
			_hist.pop_front()
	# Elemental Shield
	if p.has_milestone("elemental_shield"):
		_eshield_t -= delta
		if _eshield_t <= 0.0:
			_eshield_t = 20.0
			p.barrier = maxf(p.barrier, p.max_hp * 0.1)
			Effect.ring(p.global_position, Orders.ORDERS.elemental.color, 22.0, 0.4)
	# Stasis
	if _stasis_t > 0.0:
		_stasis_t -= delta
		p.sprite.modulate = Color(1.6, 1.4, 0.7)
		if _stasis_t <= 0.0:
			p.sprite.modulate = p.tint
	# Phoenix Form
	if phoenix_t > 0.0:
		phoenix_t -= delta
		p.sprite.offset.y = (4.0 - 16.0) - 14.0 - sin(phoenix_t * 4.0) * 3.0
		if _trail_cd <= 0.0:
			_trail_cd = 0.3
			Hazard.spawn(p.global_position, 26.0, 2.0, p.attack_damage() * 0.6 + 2.0, Color(1, 0.5, 0.15), p.team, p)
		if _burn_cd <= 0.0:
			_burn_cd = 0.5
			for e in Skills.in_circle(p.global_position, 64.0, p.team):
				e.poison(p.attack_damage() * 0.4 + 2.0, 2.0)
		if phoenix_t <= 0.0:
			p.sprite.offset.y = 4.0 - 16.0
	# Thunderstorm
	if storm_t > 0.0:
		storm_t -= delta
		_storm_cd -= delta
		if _storm_cd <= 0.0:
			_storm_cd = 0.35
			var es := Skills.in_circle(p.global_position, 240.0, p.team)
			if not es.is_empty():
				var e: Creature = es[randi() % es.size()]
				Effect.lane(e.global_position + Vector2(0, -110), Vector2.DOWN, 110.0, 5.0, Color(0.9, 0.95, 1.0))
				Effect.burst(e.global_position, Color(0.85, 0.9, 1.0), 22.0)
				Skills.hit(p, e, 1.4, {"class": "", "stun": 0.4})
	# Eye of the Hurricane
	if hurricane_t > 0.0:
		hurricane_t -= delta
		_hurr_cd -= delta
		if _hurr_cd <= 0.0:
			_hurr_cd = 0.4
			Effect.ring(p.global_position, Color(0.8, 1, 0.9, 0.6), 140.0, 0.35)
			for e in Skills.in_circle(p.global_position, 140.0, p.team):
				Skills.hit(p, e, 0.8, {"class": ""})
				if is_instance_valid(e) and not e.dead:
					e.force_move((e.global_position - p.global_position).normalized() * 220.0, 0.15)
		for pr in Game.world.overlay.get_children():   # arrows are blown away
			if pr is Projectile and pr.team != p.team and pr.position.distance_to(p.global_position) < 140.0:
				Effect.burst(pr.position, Color(0.8, 1, 0.9), 10.0)
				pr.queue_free()


# ================================================================ helpers drawn in the world
class RuneMine extends Node2D:
	var owner_p: Player
	var data: Dictionary
	var _life := 45.0
	var _arm := 0.6

	func _process(delta: float) -> void:
		_life -= delta
		_arm -= delta
		if _life <= 0.0 or not is_instance_valid(owner_p):
			queue_free()
			return
		queue_redraw()
		if _arm > 0.0:
			return
		for e in Skills._enemies(owner_p.team):
			if e.global_position.distance_to(global_position) < 26.0 + e.radius:
				_burst()
				return

	func _burst() -> void:
		var p := owner_p
		var r := float(data.radius)
		var k := 1.3 if p.skills_owned.has("rn_mines") else 1.0
		Effect.burst(global_position, Skills.CLASS_COLORS.runes, r)
		for e in Skills.in_circle(global_position, r, p.team):
			Skills.hit(p, e, float(data.mult) * k, data)
		Skills.hit_structures(p, global_position, r, float(data.mult))
		queue_free()

	func _draw() -> void:
		var mine := is_instance_valid(owner_p) and owner_p == Game.player
		var a := 0.55 if mine else 0.12   # the enemy barely sees it
		var col := Color(Skills.CLASS_COLORS.runes, a)
		draw_arc(Vector2.ZERO, 10.0, 0, TAU, 16, col, 1.5)
		for i in 3:
			var ang := TAU * i / 3.0 + Game.time
			draw_line(Vector2.from_angle(ang) * 4.0, Vector2.from_angle(ang) * 9.0, col, 1.5)


class Vortex extends Node2D:
	var kit: MageKit
	var _life := 8.0
	var _tick := 0.0
	const R := 140.0

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0 or not is_instance_valid(kit) or kit.p == null:
			queue_free()
			return
		queue_redraw()
		var p := kit.p
		for e in Skills.in_circle(global_position, R, p.team):
			e.add_status("slow", 0.3)
			if e.global_position.distance_to(global_position) > 16.0:
				e.global_position = e.global_position.move_toward(global_position, 70.0 * delta)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5
			for e in Skills.in_circle(global_position, R, p.team):
				Skills.hit(p, e, 1.0, {"class": ""})

	func _draw() -> void:
		draw_circle(Vector2.ZERO, R, Color(0.25, 0.5, 1.0, 0.18))
		for i in 4:
			var a0 := Game.time * 3.0 + TAU * i / 4.0
			draw_arc(Vector2.ZERO, R * (0.3 + 0.17 * i), a0, a0 + 2.2, 16, Color(0.6, 0.85, 1.0, 0.7), 2.0)


class TimeBubble extends Node2D:
	var kit: MageKit
	var _life := 6.0
	var _tick := 0.0
	const R := 130.0

	func _ready() -> void:
		MageKit.fields.append({"pos": global_position, "r": R, "team": kit.p.team, "k": 0.12, "until": Game.time + 6.0})

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0 or not is_instance_valid(kit) or kit.p == null:
			queue_free()
			return
		queue_redraw()
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.2
			for c in get_tree().get_nodes_in_group("creatures"):
				if not c.dead and c.team != kit.p.team and c.global_position.distance_to(global_position) <= R:
					c.add_status("timeslow", 0.35)

	func _draw() -> void:
		draw_circle(Vector2.ZERO, R, Color(1.0, 0.85, 0.4, 0.12))
		draw_arc(Vector2.ZERO, R, 0, TAU, 48, Color(1.0, 0.9, 0.5, 0.7), 2.0)
		var a := fmod(Game.time * 0.5, 1.0) * TAU
		draw_line(Vector2.ZERO, Vector2.from_angle(a) * R * 0.5, Color(1, 0.9, 0.5, 0.6), 2.0)
		draw_line(Vector2.ZERO, Vector2.from_angle(a * 12.0) * R * 0.75, Color(1, 0.9, 0.5, 0.4), 1.5)


class TimeStopFx extends Node2D:
	var kit: MageKit
	var _life := 4.0

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0 or not is_instance_valid(kit) or kit.p == null:
			queue_free()
			return
		global_position = kit.p.global_position
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 900.0, Color(0.55, 0.6, 0.85, 0.16))
		draw_arc(Vector2.ZERO, 40.0 + (4.0 - _life) * 10.0, 0, TAU, 32, Color(1, 0.9, 0.5, 0.8), 2.0)


func _shave_cooldowns(t: float) -> void:
	for i in p.cooldowns.size():
		p.cooldowns[i] = maxf(0.0, p.cooldowns[i] - t)
