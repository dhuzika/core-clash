extends Node
## Dev tool: how dense are forest structures? (count, nearest-neighbour gap, distance from spawn)
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	var L := Game.world.layout
	var f := L.pois.filter(func(q): return q.biome == Defs.B_FOREST)
	var gaps := []
	for a in f:
		var best := 1e9
		for b in f:
			if a != b:
				best = minf(best, Vector2(a.cell).distance_to(Vector2(b.cell)))
		gaps.append(best)
	gaps.sort()
	var near_spawn := f.map(func(q): return Vector2(q.cell).distance_to(Vector2(L.spawn_cell)))
	near_spawn.sort()
	var types := {}
	for q in f:
		types[q.type] = types.get(q.type, 0) + 1
	print("forest structures: %d   median gap: %d tiles   closest to spawn: %s" % [f.size(), int(gaps[gaps.size() / 2]), str(near_spawn.slice(0, 4).map(func(v): return int(v)))])
	print("  ", types)
	get_tree().quit()
