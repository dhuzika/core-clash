class_name DefenseManager
extends Node
## Fires the defenses you build (World.defenses keeps where they are).
##   arrow   quick arrows, fly over your own walls
##   bolt    ballista: slow, long range, pierces every enemy in a line
##   lob     stone thrower: arcs over everything, area damage, can't hit close
##   flame   burns whatever stands next to it
##   bell    rings when enemies approach; defenses near it fire 30% faster for a while
##   frost   frost tower: icy bolts that slow
##   venom   venom spitter: poison globs
##   zap     storm spire: lightning that jumps between up to 3 enemies, ignores walls
##   mend    mending totem: repairs your damaged buildings nearby and heals you
## They only shoot HOSTILE creatures (a calm deer or a boar you haven't angered is left alone).
## Damage = base + "lvl" x your level. Later, in raids, they'll shoot the other player.

const ACTIVE_RANGE := 45.0 * 32.0   # only defenses near you think
const RALLY_TIME := 10.0
const RALLY_TILES := 8.0

var _rally: Dictionary = {}   # defense cell -> seconds of faster fire left
var _manual_aim := Vector2.INF   # set while a player fires a machine they ride
static var inst: DefenseManager


func _ready() -> void:
	inst = self


static func mannable(od: Dictionary) -> bool:
	## Ballistas and stone throwers can be ridden: the player aims and fires them.
	return String(od.get("defense", {}).get("type", "")) in ["bolt", "lob"]


static func manned_by(c: Vector2i) -> Player:
	if inst == null:
		return null
	for pl in inst.get_tree().get_nodes_in_group("players"):
		if pl.manning == c and not pl.dead:
			return pl
	return null


func fire_manned(c: Vector2i, aim: Vector2) -> float:
	## A player riding this machine shoots at `aim`. Returns 0 if it fired, otherwise seconds until it is loaded.
	var w := Game.world
	var left := float(w.defenses.get(c, 0.0))
	if left > 0.0:
		return left
	var d: Dictionary = Defs.obj(w.get_object(c)).get("defense", {})
	if not mannable({"defense": d}):
		return -1.0
	_manual_aim = aim
	var ok := fire(c, d)
	_manual_aim = Vector2.INF
	if ok:
		w.defenses[c] = float(d.cd)
		return 0.0
	return -1.0


func _process(delta: float) -> void:
	if Game.net and Game.net.in_raid_view:
		return
	if RaidMode.current != null and RaidMode.current.phase != "raid":   # Raid vs Bot prep: look at the base safely
		return
	var w := Game.world
	var p := Game.player
	if w == null or p == null:
		return
	for c in _rally.keys():
		_rally[c] -= delta
		if _rally[c] <= 0.0:
			_rally.erase(c)
	for c in w.defenses.keys():
		var pos := w.cell_pos(c)
		var rider := manned_by(c)
		if rider == null and pos.distance_to(p.global_position) > ACTIVE_RANGE:
			continue
		var rate := 1.3 if _rally.has(c) else 1.0
		w.defenses[c] = float(w.defenses[c]) - delta * rate
		if rider != null:   # the rider fires it by hand
			w.defenses[c] = maxf(0.0, float(w.defenses[c]))
			continue
		if w.defenses[c] > 0.0:
			continue
		var d: Dictionary = Defs.obj(w.get_object(c)).get("defense", {})
		if d.is_empty():
			continue
		if fire(c, d):
			w.defenses[c] = float(d.cd)
		else:
			w.defenses[c] = 0.25   # nothing to shoot: look again soon


const SIEGE_MULT := 3.0   # ballistas and stone throwers wreck buildings

var _team := "player"     # whose defense is firing right now (the raider can build siege weapons too)


func damage(d: Dictionary) -> float:
	var who: Player = Game.player
	if _team != "player" and Game.match_mgr and Game.match_mgr.raider != null and is_instance_valid(Game.match_mgr.raider):
		who = Game.match_mgr.raider
	var lvl := who.level if who else 1
	return float(d.get("dmg", 0.0)) + float(d.get("lvl", 0.0)) * lvl


func _owner_player() -> Player:
	if _team != "player" and Game.match_mgr and Game.match_mgr.raider != null and is_instance_valid(Game.match_mgr.raider):
		return Game.match_mgr.raider
	return Game.player


func _nearest_structure(pos: Vector2, rng: float, min_rng: float) -> Vector2i:
	## Siege: the closest enemy building in range (none = (-99999, -99999)).
	var w := Game.world
	var best := Vector2i(-99999, -99999)
	var bd := rng
	for sc in w.structures_in(pos, rng, _team):
		var dd := w.cell_pos(sc).distance_to(pos)
		if dd >= min_rng and dd < bd:
			bd = dd
			best = sc
	return best


func fire(c: Vector2i, d: Dictionary) -> bool:
	var prev := CombatLog.push(String(Defs.obj(Game.world.get_object(c)).name).capitalize(), null)   # the arena / raid report
	var ok := _fire(c, d)
	CombatLog.pop(prev)
	return ok


func _fire(c: Vector2i, d: Dictionary) -> bool:
	var w := Game.world
	var pos := w.cell_pos(c)
	_team = w.owner_of(c)
	match String(d.type):
		"bell":
			return _bell(c, d)
		"trick":   # Trickster's fake chest: bursts when something gets close
			if _targets(pos, float(d.range), 0.0, false).is_empty() and Skills.in_circle(pos, float(d.range), _team).is_empty():
				return false
			Effect.burst(pos, Color(0.6, 0.9, 0.3), 70.0)
			Hazard.spawn(pos, 70.0, 5.0, damage(d) * 0.5, Color(0.55, 0.9, 0.3), _team, _owner_player())
			for e in Skills.in_circle(pos, 70.0, _team):
				e.take_damage(damage(d), null)
				if is_instance_valid(e) and not e.dead:
					e.add_status("stun", 2.0)
					e.poison(damage(d) * 0.4, 5.0)
			Game.message("Your trick chest bursts!", Color(0.8, 0.6, 1))
			w.set_object(c, 0)
			return true
		"mend":
			return _mend(c, d)
		"zap":
			var ts := _targets(pos, float(d.range), 0.0, false)
			if ts.is_empty():
				return false
			var from := pos + Vector2(0, -30)
			var dmg := damage(d)
			for i in mini(int(d.get("chain", 3)), ts.size()):
				var e: Creature = ts[i]
				Effect.lane(from, (e.global_position - from).normalized(), from.distance_to(e.global_position), 5.0, Color(0.7, 0.75, 1.0))
				Effect.burst(e.global_position, Color(0.7, 0.75, 1.0), 14.0)
				from = e.global_position
				e.take_damage(dmg, _owner_player() if _team != "player" else null)
				if is_instance_valid(e) and not e.dead and i == 0:
					e.add_status("stun", 0.3)
				dmg *= 0.75
			return true
		"flame":
			var hit := false
			for e in _targets(pos, float(d.range), 0.0, false):
				e.take_damage(damage(d), _owner_player() if _team != "player" else null)
				if is_instance_valid(e) and not e.dead:
					e.poison(damage(d) * 0.5, float(d.get("burn", 3.0)))
				hit = true
			if hit:
				Effect.ring(pos, Color(1.0, 0.55, 0.2), float(d.range), 0.3)
				Effect.burst(pos + Vector2(0, -10), Color(1.0, 0.6, 0.2), 20.0)
			return hit
		"lob":
			var ts := _targets(pos, float(d.range), float(d.get("min", 0.0)), false) if _manual_aim == Vector2.INF else []
			var at: Vector2
			if _manual_aim != Vector2.INF:   # ridden: lands where the rider aims (within its range)
				var off := _manual_aim - pos
				at = pos + off.normalized() * clampf(off.length(), float(d.get("min", 0.0)), float(d.range))
			elif not ts.is_empty():
				var t: Creature = ts[0]
				at = t.global_position + t.velocity * 0.6   # lead the target a little
			else:
				var sc := _nearest_structure(pos, float(d.range), float(d.get("min", 0.0)))
				if sc.x < -9999:
					return false
				at = w.cell_pos(sc)
			var r := float(d.radius)
			var dmg := damage(d)
			var team := _team
			var src := _owner_player()
			Effect.burst(pos + Vector2(0, -20), Color(0.6, 0.5, 0.4), 10.0)
			Effect.telegraph(at, Color(0.75, 0.6, 0.45), r, 0.8)
			get_tree().create_timer(0.8).timeout.connect(func():
				Effect.burst(at, Color(0.7, 0.6, 0.5), r)
				for e in Skills.in_circle(at, r, team):
					e.take_damage(dmg, null)
					if is_instance_valid(e) and not e.dead:
						e.add_status("slow", 1.0)
				for sc2 in Game.world.structures_in(at, r * 0.6, team):
					Game.world.damage_structure(sc2, dmg * SIEGE_MULT, src if is_instance_valid(src) else null, team))
			return true
		"arrow", "bolt", "frost", "venom":
			var ts := _targets(pos, float(d.range), 0.0, true) if _manual_aim == Vector2.INF else []
			var aim: Vector2
			var siege := Vector2i(-99999, -99999)
			if _manual_aim != Vector2.INF:   # ridden: shoots where the rider aims
				aim = _manual_aim
			elif not ts.is_empty():   # lead a moving target, so walking doesn't dodge every shot
				var spd := 560.0 if d.type == "bolt" else 460.0
				var tv: Vector2 = ts[0].velocity
				aim = ts[0].global_position
				for k in 2:
					aim = ts[0].global_position + tv * (pos.distance_to(aim) / spd)
			elif d.type == "bolt":   # a ballista with nobody to shoot fires at enemy buildings
				siege = _nearest_structure(pos, float(d.range), 0.0)
				if siege.x < -9999:
					return false
				aim = w.cell_pos(siege)
			else:
				return false
			var start := pos + Vector2(0, -18)
			if not ts.is_empty():
				aim += Vector2(0, -8)   # aim at the body
			var dir := (aim - start).normalized()
			var pr := Projectile.new()
			pr.team = _team
			pr.style = "arrow"
			pr.position = start + dir * (14.0 if _team == "player" else 26.0)   # siege bolts start clear of their own machine
			pr.vel = dir * (560.0 if d.type == "bolt" else 460.0)
			pr.max_range = float(d.range) + 20.0
			pr.damage = damage(d)
			pr.hit_radius = 7.0 if d.type == "bolt" else 4.0
			pr.over_walls = _team == "player"   # the defender's towers shoot over their own walls
			pr.pierce = d.type == "bolt"
			pr.color = Color(0.85, 0.75, 0.5)
			pr.source_name = CombatLog.source
			if d.type == "frost":
				pr.style = "orb"
				pr.color = Color(0.6, 0.85, 1.0)
				pr.effect = {"slow": float(d.get("slow", 2.0))}
			elif d.type == "venom":
				pr.style = "orb"
				pr.color = Color(0.5, 0.9, 0.3)
				pr.poison = true
				pr.owner_creature = _owner_player()
			if d.type == "bolt":
				var team := _team
				var src := _owner_player()
				var bdmg := damage(d) * SIEGE_MULT
				pr.on_impact = func(at: Vector2):
					var hc := Game.world.world_to_cell(at + dir * 6.0)
					if Game.world.can_damage_structure(hc, team):
						Game.world.damage_structure(hc, bdmg, src if is_instance_valid(src) else null, team)
			w.overlay.add_child(pr)
			return true
	return false


func _targets(pos: Vector2, rng: float, min_rng: float, need_sight: bool) -> Array:
	var out := []
	var cands: Array = get_tree().get_nodes_in_group("enemies")
	for pl in get_tree().get_nodes_in_group("players"):
		if pl.team != _team:   # the other player in a 1v1
			cands.append(pl)
	for a in get_tree().get_nodes_in_group("allies"):
		if a.team != _team:
			cands.append(a)
	for e in cands:
		if e.dead or e.disguised:
			continue
		if e is Enemy and (not e.hostile or e.def.get("temper", "") == "passive"):
			continue
		var dist: float = pos.distance_to(e.global_position)
		if dist > rng or dist < min_rng:
			continue
		if need_sight and not _sight(pos, e.global_position):
			continue
		out.append(e)
	out.sort_custom(func(a, b): return pos.distance_squared_to(a.global_position) < pos.distance_squared_to(b.global_position))
	return out


func _sight(a: Vector2, b: Vector2) -> bool:
	## Trees, rocks and mountains block a shot; your own buildings don't (towers shoot over them).
	var w := Game.world
	var steps := maxi(1, int(a.distance_to(b) / 12.0))
	var start := w.world_to_cell(a)
	for i in range(1, steps):
		var c := w.world_to_cell(a.lerp(b, float(i) / steps))
		if c == start:
			continue
		var g := Defs.ground(w.get_ground(c))
		if not g.walk and not g.get("low", false):
			return false
		var od := Defs.obj(w.get_object(c))
		if od.get("block", false) and not od.has("build"):
			return false
	return true


func _mend(c: Vector2i, d: Dictionary) -> bool:
	## Repairs the most damaged friendly building nearby, and heals its owner if they stand close.
	var w := Game.world
	var pos := w.cell_pos(c)
	var amount := damage(d)
	var did := false
	var hurt := []
	for sc in w.struct_hp.keys():
		if w.owner_of(sc) == _team and w.cell_pos(sc).distance_to(pos) <= float(d.range) and w.structure_hp(sc) < w.structure_max(sc):
			hurt.append(sc)
	hurt.sort_custom(func(a, b): return w.structure_hp(a) / w.structure_max(a) < w.structure_hp(b) / w.structure_max(b))
	for i in mini(3, hurt.size()):   # up to 3 buildings each pulse
		var sc: Vector2i = hurt[i]
		var left := minf(w.structure_max(sc), w.structure_hp(sc) + amount)
		if left >= w.structure_max(sc):
			w.struct_hp.erase(sc)
		else:
			w.struct_hp[sc] = left
		w.structure_hit.emit(sc)
		Effect.burst(w.cell_pos(sc), Color(0.5, 1.0, 0.6), 14.0)
		did = true
	var who := _owner_player()
	if who != null and not who.dead and who.team == _team and who.global_position.distance_to(pos) <= float(d.range) and who.hp < who.max_hp:
		who.heal(amount * 0.25)
		did = true
	if did:
		Effect.ring(pos, Color(0.5, 1.0, 0.6), float(d.range), 0.4)
	return did


func _bell(c: Vector2i, d: Dictionary) -> bool:
	var w := Game.world
	var pos := w.cell_pos(c)
	if _targets(pos, float(d.range), 0.0, false).is_empty():
		return false
	Effect.ring(pos, Color(1.0, 0.85, 0.4), float(d.range), 0.8)
	Game.float_text(pos + Vector2(0, -50), "DONG! DONG!", Color(1, 0.85, 0.4))
	Game.message("The watch bell rings! Enemies near your defenses.", Color(1, 0.85, 0.4))
	for o in w.defenses.keys():
		if Vector2(o).distance_to(Vector2(c)) <= RALLY_TILES:
			_rally[o] = RALLY_TIME
	return true
