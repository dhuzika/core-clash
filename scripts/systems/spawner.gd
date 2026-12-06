class_name Spawner
extends Node
## Natural-feeling spawns just outside the view.
## A spot's habitat (near water, dense trees, open ground, near an anthill), the
## zone's danger level, day/night and a slow "local favourite" noise per creature
## decide what appears — so one valley is full of boars and the next of foxes.
## Some creatures come in groups/parties. Bandit and goblin camps get guards.

const DAY_CAP := 12
const NIGHT_CAP := 16
const MATCH_SPAWN_K := 0.35   # staging + raid: about a third of the creatures, spawning ~3x slower
const TREES := [Defs.O_TREE, Defs.O_PINE, Defs.O_JUNGLE_TREE, Defs.O_SNOW_PINE, Defs.O_PALM]

var _t := 2.0
var _theme: Dictionary = {}      # kind -> FastNoiseLite
var _camps: Dictionary = {}      # poi index -> {refs, killed, total, cleared_at}
var _camp_t := 0.0


func _process(delta: float) -> void:
	if Game.net and Game.net.in_raid_view:
		return
	var p := _focus()
	if p == null or p.dead or Game.cheats.get("no_spawns", false) or Game.world.is_dungeon(p.cell()):
		return
	_camp_t -= delta
	if _camp_t <= 0.0:
		_camp_t = 1.0
		_update_camps(p)
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.5
	var w := Game.world
	var night := Game.is_night()
	var in_cave := w.is_cave(p.cell())
	var roaming := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.home == Vector2.INF:
			roaming += 1
	# fewer creatures while the 1v1 is on (staging + raid): the fight is between the players
	var match_k := 1.0
	if Game.match_mgr != null and is_instance_valid(Game.match_mgr) and Game.match_mgr.phase in ["staging", "raid"]:
		match_k = MATCH_SPAWN_K
		_t = 4.0
	if roaming >= roundi((NIGHT_CAP if night or in_cave else DAY_CAP) * match_k):
		return
	# an active lure nearby draws its creatures in from the surroundings
	for lc in w.lures:
		var lpos := w.cell_pos(lc)
		if lpos.distance_to(p.global_position) < 700.0 and randf() < 0.45:
			var kinds: Array = Defs.obj(w.get_object(lc)).get("lure", [])
			var zone := w.level_at(lc)
			var fits := kinds.filter(func(k): return Monsters.MONSTERS.has(k) and Monsters.world_of(k) == w.kind and Monsters.MONSTERS[k].get("rarity", 0.0) > 0.0 and zone >= int(Monsters.MONSTERS[k].lvl[0]) - 3 and (not Monsters.MONSTERS[k].get("night", false) or night))
			if not fits.is_empty():
				var spot := lpos + Vector2.from_angle(randf() * TAU) * randf_range(380.0, 480.0)
				if w.is_walkable(w.world_to_cell(spot)):
					var k: String = fits[randi() % fits.size()]
					spawn_party(k, spot, Monsters.clamp_level(Monsters.get_def(k), zone))
					return
	for attempt in 6:
		var ang := randf() * TAU
		var pos := p.global_position + Vector2(cos(ang), sin(ang)) * randf_range(330.0, 470.0)
		var c := w.world_to_cell(pos)
		if not w.is_walkable(c) or w.is_cave(c) != in_cave:
			continue
		var pick := pick_for(c, night)
		if pick.is_empty():
			return
		spawn_party(pick.kind, w.cell_pos(c), pick.level)
		return


# ---------------------------------------------------------------- choosing
func habitat(c: Vector2i) -> Dictionary:
	var w := Game.world
	var tags := {}
	var trees := 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if w.get_object(c + Vector2i(dx, dy)) in TREES:
				trees += 1
	if trees >= 8:
		tags["dense"] = true
	elif trees <= 2:
		tags["open"] = true
	for dy in range(-4, 5, 2):
		for dx in range(-4, 5, 2):
			var g := w.get_ground(c + Vector2i(dx, dy))
			if g == Defs.G_WATER or g == Defs.G_SHALLOW:
				tags["water"] = true
	for dy in range(-7, 8, 2):
		for dx in range(-7, 8, 2):
			if w.get_object(c + Vector2i(dx, dy)) == Defs.O_ANTHILL:
				tags["anthill"] = true
	return tags


func _theme_mult(kind: String, c: Vector2i) -> float:
	if not _theme.has(kind):
		var n := FastNoiseLite.new()
		n.seed = Game.world_seed + kind.hash()
		n.frequency = 0.006
		_theme[kind] = n
	var v: float = _theme[kind].get_noise_2d(c.x, c.y)
	return 0.25 + 1.75 * clampf((v + 0.5) / 1.0, 0.0, 1.0)


func pick_for(c: Vector2i, night: bool) -> Dictionary:
	var w := Game.world
	var zone := w.level_at(c)
	var bio := w.get_biome(c)
	var tags := habitat(c)
	var total := 0.0
	var options := []
	var roster: String = Monsters.BIOME_ROSTERS.get(bio, "")   # e.g. the snow has its own creatures
	var own_levels := roster != "" or bio == Defs.B_FOREST or bio == Defs.B_BEACH
	for kind in Monsters.MONSTERS:
		var d: Dictionary = Monsters.MONSTERS[kind]
		var weight := float(d.get("rarity", 0.0))
		if weight <= 0.0:
			continue
		if Monsters.world_of(kind) != Game.world.kind:   # medieval creatures never show up in the sci-fi world (and back)
			continue
		if String(d.get("biome", "")) != roster:   # snow creatures stay in the snow, forest ones out of it
			continue
		if d.get("night", false) and not night:
			continue
		var lo := int(d.lvl[0])
		var hi := int(d.lvl[1])
		if own_levels:
			if zone < lo - 3:
				continue
			elif zone < lo:
				weight *= 0.35
			elif zone > hi:
				weight *= maxf(0.1, 1.0 - (zone - hi) * 0.1)
		for h in d.get("habitat", {}):
			if tags.has(h):
				weight *= float(d.habitat[h])
			elif h == "anthill":
				weight *= 0.12
			elif h == "water":
				weight *= 0.3
		if bio == Defs.B_BEACH and not tags.has("water"):
			weight *= 0.4
		weight *= _theme_mult(kind, c)
		if weight > 0.0:
			options.append([kind, weight])
			total += weight
	if total <= 0.0:
		return {}
	var r := randf() * total
	for o in options:
		r -= o[1]
		if r <= 0.0:
			var d: Dictionary = Monsters.MONSTERS[o[0]]
			var lvl := roundi(zone + randf_range(-2.0, 2.0))
			# outside the forest (until those biomes get their own monsters) use the zone level
			if own_levels:
				lvl = Monsters.clamp_level(d, lvl)
			return {"kind": o[0], "level": maxi(1, lvl)}
	return {}


# ---------------------------------------------------------------- spawning
static func spawn(kind: String, pos: Vector2, level: int = 0) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.level = level
	e.position = pos
	Game.world.ysort.add_child(e)
	return e


func spawn_party(kind: String, pos: Vector2, level: int, home: Vector2 = Vector2.INF, members: Array = [], spread: int = 0) -> Array:
	## spread: tiles around pos the members stand in (big bases: guards all over, not in a clump)
	var d := Monsters.get_def(kind)
	if members.is_empty():
		if d.has("party"):
			members = d.party
		else:
			var g: Array = d.get("group", [1, 1])
			members = [[kind, g[0], g[1], 0]]
	Enemy._group_counter += 1
	var gid := Enemy._group_counter
	var in_forest := Game.world.get_biome(Game.world.world_to_cell(pos)) in [Defs.B_FOREST, Defs.B_BEACH]
	var out := []
	for m in members:
		if level < int(m[3]):
			continue
		for i in randi_range(int(m[1]), int(m[2])):
			var spot := _free_spot_near(pos, spread if spread > 0 else 3 + out.size() / 3)
			if spot == Vector2.INF:
				continue
			var md := Monsters.get_def(m[0])
			var lvl: int = level
			if in_forest:
				lvl = Monsters.clamp_level(md, level + randi_range(-1, 1))
			var e := spawn(m[0], spot, lvl)
			e.group_id = gid
			e.home = home
			out.append(e)
	return out


func _free_spot_near(pos: Vector2, r: int) -> Vector2:
	var w := Game.world
	var c := w.world_to_cell(pos)
	for attempt in 12:
		var n := c + Vector2i(randi_range(-r, r), randi_range(-r, r))
		if w.is_walkable(n):
			return w.cell_pos(n) + Vector2(randf_range(-6, 6), randf_range(-6, 6))
	return Vector2.INF


# ---------------------------------------------------------------- homes + visitors
## Creature homes (dens, nests, camps, graveyards...) keep their creatures around
## and refill them after a while — unless you destroyed the home's core object.
## Random places (cabins, ruins, wagons...) sometimes have visitors: rolled once.
func _update_camps(p: Player) -> void:
	var w := Game.world
	var pois: Array = w.layout.pois
	var night := Game.is_night()
	for i in pois.size():
		var poi: Dictionary = pois[i]
		var d: Dictionary = Structures.DEFS.get(poi.type, {})
		if not d.has("home") and not d.has("occupants"):
			continue
		var center := w.cell_pos(poi.cell)
		if p.global_position.distance_to(center) > 24.0 * World.TS:
			continue
		var st: Dictionary = _camps.get(i, {})
		if d.has("occupants"):
			if st.get("rolled", false):
				continue
			st["rolled"] = true
			_camps[i] = st
			var rng := RandomNumberGenerator.new()
			rng.seed = int(poi.seed)
			var zone := w.level_at(poi.cell)
			for occ in d.occupants:
				var min_lvl := int(Monsters.get_def(occ.party[0][0]).lvl[0])
				if zone < min_lvl - 2:
					continue  # too dangerous a visitor for this part of the forest
				if rng.randf() < float(occ.chance) and (not occ.get("night", false) or night):
					spawn_party(occ.party[0][0], center, w.level_at(poi.cell), center, occ.party)
					break
			continue
		# a home
		var home: Dictionary = d.home
		if home.get("night", false) and not night:
			continue
		if poi.core != null and not Defs.obj(w.get_object(poi.core)).get("nest", false):
			continue  # its heart was destroyed: nothing lives here any more
		if not st.is_empty():
			var alive: Array = st.refs.filter(func(e): return is_instance_valid(e) and not e.dead)
			if not alive.is_empty():
				continue
			if st.killed >= st.total and Game.time - st.cleared_at < float(home.get("respawn", 300.0)):
				continue
		var lvl := w.level_at(poi.cell)
		var guards := spawn_party(home.party[0][0], center, lvl, center, home.party, int(home.get("spread", 0)))
		st = {"refs": guards, "killed": 0, "total": guards.size(), "cleared_at": 0.0}
		_camps[i] = st
		for g in guards:
			g.died_signal.connect(func():
				st.killed += 1
				if st.killed >= st.total:
					st.cleared_at = Game.time
					if poi.core != null:
						Game.message("Cleared! Destroy the %s so they don't come back." % Defs.obj(w.get_object(poi.core)).get("name", "nest"), Color(1, 0.9, 0.5))
					else:
						Game.message("Area cleared!", Color(1, 0.9, 0.5)))


var _focus_i := 0


func _focus() -> Player:
	## Who creatures spawn around: us, and (2v2) a teammate playing on our island, taking turns.
	if Game.net == null or Game.net.guests.is_empty():
		return Game.player
	var all: Array = [Game.player]
	for g in Game.net.guests.values():
		if is_instance_valid(g) and not g.dead:
			all.append(g)
	if _t > 0.05:   # same focus until the next spawn attempt
		return all[_focus_i % all.size()]
	_focus_i += 1
	return all[_focus_i % all.size()]
