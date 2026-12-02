class_name RaidBase
## A random defender base for Raid vs Bot, built with the same buildings (and the same 1v1 limits:
## 2 arrow, 2 frost, 2 venom towers, 1 storm spire, 1 mending totem) a real defender uses.
##
##   small   the core inside one ring of stone walls (one door), 2 arrow towers, a few traps
##   medium  + an outer ring (wood / stone / palisade) with 2 doors, frost towers, more traps
##   large   + iron walls, venom towers, a storm spire, a mending totem, a watch bell, mines
## Rings are round or square at random, doors and towers land in random spots. Everything is owned
## by the defender's team ("player": the bot defends, you raid as "raider").

const SIZES := ["small", "medium", "large"]
const INNER_R := 3                 # tiles from the core to the inner wall ring (outside it you can't reach the core)
const OUTER_R := {"small": 0, "medium": 7, "large": 8}
const CLEAR_R := 16                # flat ground around the base


static func build(w: World, center: Vector2i, size: String, rng: RandomNumberGenerator) -> Dictionary:
	## Builds the base around `center`. Returns {core: cell, radius: tiles, inside: [cells inside the inner ring]}.
	for y in range(-CLEAR_R, CLEAR_R + 1):
		for x in range(-CLEAR_R, CLEAR_R + 1):
			var c := center + Vector2i(x, y)
			w.set_ground(c, Defs.G_GRASS)
			w.set_object(c, 0)
			w.struct_hp.erase(c)
			w.owners.erase(c)
			w.defenses.erase(c)
	var round_rings := rng.randf() < 0.5
	var used := {}
	_put(w, center, "core", used)
	# inner ring: stone (iron on large), one door
	var inner := _ring(INNER_R, round_rings)
	var spots_i := _door_spots(inner)
	var door_i: Vector2i = spots_i[rng.randi() % spots_i.size()]
	for d in inner:
		_put(w, center + d, "door" if d == door_i else ("iron_wall" if size == "large" and rng.randf() < 0.5 else "stone_wall"), used)
	_keep_clear(door_i, center, used)
	var inside := []
	for y in range(-INNER_R + 1, INNER_R):
		for x in range(-INNER_R + 1, INNER_R):
			var d := Vector2i(x, y)
			if d != Vector2i.ZERO and not used.has(center + d) and _inside(d, INNER_R, round_rings):
				inside.append(center + d)
	# arrow towers inside the inner ring
	inside.shuffle()
	var towers := {"arrow_tower": 2}
	var out_r: int = OUTER_R[size]
	if size != "small":
		towers["frost_tower"] = 2
	if size == "large":
		towers["venom_tower"] = 2
		towers["storm_spire"] = 1
		towers["mending_totem"] = 1
		towers["watch_bell"] = 1
	var free_inside := inside.duplicate()
	for i in towers.get("arrow_tower", 0):
		if free_inside.size() > 4:   # keep room for the defender to stand
			_put(w, free_inside.pop_back(), "arrow_tower", used)
	towers.erase("arrow_tower")
	if out_r > 0:
		var outer := _ring(out_r, round_rings)
		var doors := []
		var spots_o := _door_spots(outer)
		while doors.size() < 2:
			var d: Vector2i = spots_o[rng.randi() % spots_o.size()]
			if not d in doors:
				doors.append(d)
		var mat: String = ["wood_wall", "stone_wall", "palisade"][rng.randi() % 3]
		for d in outer:
			var id := mat
			if d in doors:
				id = "iron_door" if size == "large" else "door"
			elif size == "large" and rng.randf() < 0.35:
				id = "iron_wall"
			_put(w, center + d, id, used)
		for d in doors:
			_keep_clear(d, center, used)
		# the rest of the towers between the rings
		var ring_gap := []
		for y in range(-out_r + 1, out_r):
			for x in range(-out_r + 1, out_r):
				var d := Vector2i(x, y)
				var c := center + d
				if not used.has(c) and _inside(d, out_r - 1, round_rings) and not _inside(d, INNER_R + 1, round_rings):
					ring_gap.append(c)
		ring_gap.shuffle()
		for id in towers:
			for i in int(towers[id]):
				if not ring_gap.is_empty():
					_put(w, ring_gap.pop_back(), id, used)
		# traps between the rings
		var traps := ["spike_trap", "bear_trap", "tar_pit", "web_trap", "tripwire"] + (["blast_mine", "fire_grate"] if size == "large" else [])
		for i in (5 if size == "medium" else 9):
			if not ring_gap.is_empty():
				_put(w, ring_gap.pop_back(), traps[rng.randi() % traps.size()], used)
	# traps on the approach, outside the last ring
	var edge := (out_r if out_r > 0 else INNER_R) + 1
	for i in (3 if size == "small" else 4):
		var ang := rng.randf() * TAU
		var c := center + Vector2i(Vector2.from_angle(ang) * float(edge + rng.randi_range(0, 2)))
		if not used.has(c):
			_put(w, c, ["spike_trap", "bear_trap", "tar_pit"][rng.randi() % 3], used)
	var door_cells := []
	for c in used:
		if Defs.obj(w.get_object(c)).has("use"):
			door_cells.append(c)
	return {"core": center, "radius": maxi(out_r, INNER_R), "inside": inside.filter(func(c): return not used.has(c)), "doors": door_cells}


static func _put(w: World, c: Vector2i, id: String, used: Dictionary) -> void:
	w.place(c, Items.get_def(id))
	used[c] = true


static func _door_spots(ring: Array) -> Array:
	## Ring cells a door can go in: a straight piece of wall, walkable in and out without squeezing
	## past a corner (a door on a corner can only be reached diagonally, so nobody gets through).
	var have := {}
	for d in ring:
		have[d] = true
	var out := []
	for d in ring:
		for a in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not have.has(d + a) and not have.has(d - a) and have.has(d + Vector2i(a.y, a.x)) and have.has(d - Vector2i(a.y, a.x)):
				out.append(d)
				break
	return out if not out.is_empty() else ring


static func _keep_clear(door: Vector2i, center: Vector2i, used: Dictionary) -> void:
	## No tower or trap right in front of or behind a door.
	for a in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not used.has(center + door + a):
			used[center + door + a] = true


static func _inside(d: Vector2i, r: int, round_ring: bool) -> bool:
	return Vector2(d).length() < float(r) + 0.5 if round_ring else maxi(absi(d.x), absi(d.y)) <= r


static func _ring(r: int, round_ring: bool) -> Array:
	## The wall cells of a ring of radius r, closed for walking: where a round ring only touches
	## diagonally, the corner cell is added too.
	var out := []
	for y in range(-r - 1, r + 2):
		for x in range(-r - 1, r + 2):
			var d := Vector2i(x, y)
			if _inside(d, r, round_ring) and not _inside(d, r - 1, round_ring):
				out.append(d)
	var have := {}
	for d in out:
		have[d] = true
	for d in out.duplicate():
		for dg in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n: Vector2i = d + dg
			if have.has(n) and not have.has(Vector2i(n.x, d.y)) and not have.has(Vector2i(d.x, n.y)):
				var fill := Vector2i(n.x, d.y) if Vector2(Vector2i(n.x, d.y)).length() > Vector2(Vector2i(d.x, n.y)).length() else Vector2i(d.x, n.y)
				have[fill] = true
				out.append(fill)
	return out
