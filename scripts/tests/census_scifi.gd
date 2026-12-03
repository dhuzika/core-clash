extends Node
## Dev tool: what the sci-fi world is made of.
##   godot --headless --path . -- --world=scifi --seed=5 --census-scifi
## Points of interest by type, objects per 1000 land tiles in each biome (what you can gather),
## and how far from spawn each danger level starts (how fast it ramps up).
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	var w := Game.world
	var L := w.layout
	print("world %dx%d, spawn %s" % [L.W, L.H, str(L.spawn_cell)])
	var types := {}
	for q in L.pois:
		var k := "%s/%s" % [Defs.biome(q.biome).name, q.type]
		types[k] = types.get(k, 0) + 1
	var keys := types.keys()
	keys.sort()
	for k in keys:
		print("  POI %-40s %d" % [k, types[k]])
	# objects per biome, sampled
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var objs := {}
	var land := {}
	var lvl_dist := {}   # level step -> nearest tile from spawn
	for i in 40000:
		var c := Vector2i(rng.randi_range(0, L.W - 1), rng.randi_range(0, L.H - 1))
		var b := L.biome[L.coarse_index_at(Vector2(c))]
		if b != Defs.B_COLONY and b != Defs.B_XENO:
			continue
		var g := w.get_ground(c)
		if not Defs.ground(g).walk and Defs.obj(w.get_object(c)).is_empty():
			continue
		land[b] = land.get(b, 0) + 1
		var o := w.get_object(c)
		var key := "%s|%s" % [b, Defs.obj(o).get("name", "-") if o != 0 else "-"]
		objs[key] = objs.get(key, 0) + 1
		var lv := L.level_at(c)
		var step := int(lv / 5) * 5
		var d := Vector2(c).distance_to(Vector2(L.spawn_cell))
		if d < float(lvl_dist.get(step, 1e9)):
			lvl_dist[step] = d
	for b in [Defs.B_COLONY, Defs.B_XENO]:
		print("%s: %d sampled land tiles (%d%%)" % [Defs.biome(b).name, land.get(b, 0), 100 * land.get(b, 0) / maxi(1, land.get(Defs.B_COLONY, 0) + land.get(Defs.B_XENO, 0))])
		var rows := []
		for k in objs:
			if String(k).begins_with("%s|" % b) and not String(k).ends_with("|-"):
				rows.append([String(k).split("|")[1], objs[k]])
		rows.sort_custom(func(a, z): return a[1] > z[1])
		for r in rows:
			print("    %-26s %5.1f per 1000 tiles" % [r[0], 1000.0 * r[1] / maxf(1.0, land.get(b, 0))])
	var steps := lvl_dist.keys()
	steps.sort()
	for s in steps:
		print("  danger %2d+ starts %d tiles from spawn" % [s, int(lvl_dist[s])])
	get_tree().quit()
