class_name WorldLayout
extends RefCounted
## The big picture of a world, decided once per run on a coarse grid
## (1 coarse cell = SCALE x SCALE tiles). Every run is different, but the
## structure is always the same:
##   - an island; you spawn on the coast where forest meets beach
##   - biome tiers by WALKING distance from spawn:
##       tier 1  forest + beach            levels 1-25
##       tier 2  jungle / desert / snow    levels 25-50  (random patches, 3-5 of them)
##       tier 3  hills                     levels 50-75
##       tier 4  volcano at the far end    levels 70-100
##   - difficulty rises smoothly inside each tier (the end of the forest is harder)
##   - mountain ridges and rivers make several routes, but everything stays reachable
##   - points of interest and cave entrances scattered with spacing rules
## Fine detail (individual trees, rocks...) is generated per chunk by ChunkGen.

const SCALE := 8
const CAVE_SIZE := 96
const CAVE_STRIDE := 112
const CAVE_COLS := 4
const DUNGEON_COLS := 2      # dungeon interiors are laid out in 2 columns

var seed := 0
var kind := "medieval"   # "medieval" or "scifi" (Defs.WORLDS): decides biomes, structures, caves, dungeons
var W := 0            # overworld size in tiles
var H := 0
var cw := 0           # coarse size
var ch := 0
var total_width := 0  # overworld + the cave strip to the right

var land := PackedByteArray()
var biome := PackedByteArray()
var region := PackedInt32Array()
var dist := PackedFloat32Array()     # normalised walking distance from spawn (0..1), -1 = ocean
var coastd := PackedFloat32Array()   # coarse cells to the ocean
var level := PackedFloat32Array()
var ridge := PackedByteArray()

var regions: Array = []      # {center, area, coastal, avg, biome, tier, nb: {}}
var spawn_coarse := Vector2i.ZERO
var spawn_cell := Vector2i.ZERO
var volcano_center := Vector2i.ZERO
var rivers: Array = []       # Array of PackedVector2Array in tile coords
var pois: Array = []         # {type, cell, biome, level, cells, core, seed}
var poi_chunks: Dictionary = {}   # chunk -> [poi index]
var trails: Array = []            # [Vector2, Vector2] segments
var trail_chunks: Dictionary = {} # chunk -> [trail index]
var caves: Array = []        # {id, entrance, level, biome, origin, grid(lazy), exit}
var dungeons: Array = []     # {id, entrance, size, theme, level, origin, ...generated lazily by Dungeons.build}
var dungeon_x0 := 0

var rng := RandomNumberGenerator.new()
var n_warp_x: FastNoiseLite
var n_warp_y: FastNoiseLite
var n_detail: FastNoiseLite
var n_lake: FastNoiseLite
var n_forest: FastNoiseLite
var n_lava: FastNoiseLite
var n_beach: FastNoiseLite
var n_edge_x: FastNoiseLite
var n_edge_y: FastNoiseLite
var n_rock: FastNoiseLite
var n_flower: FastNoiseLite



func generate(p_seed: int, w: int, h: int, p_kind: String = "medieval") -> void:
	seed = p_seed
	kind = p_kind
	W = w
	H = h
	cw = w / SCALE
	ch = h / SCALE
	dungeon_x0 = W + 64 + CAVE_COLS * CAVE_STRIDE + 64
	total_width = dungeon_x0 + DUNGEON_COLS * Dungeons.STRIDE + 32
	rng.seed = seed
	n_warp_x = _noise(seed + 101, 0.035, 2)
	n_warp_y = _noise(seed + 102, 0.035, 2)
	n_detail = _noise(seed + 103, 0.06, 2)
	n_lake = _noise(seed + 104, 0.022, 3)
	n_forest = _noise(seed + 105, 0.03, 2)
	n_lava = _noise(seed + 106, 0.012, 2)
	n_beach = _noise(seed + 107, 0.02, 1)
	n_edge_x = _noise(seed + 108, 0.16, 2)
	n_edge_y = _noise(seed + 109, 0.16, 2)
	n_rock = _noise(seed + 110, 0.035, 2)
	n_flower = _noise(seed + 111, 0.045, 1)

	_make_island()
	_make_coast_distance()
	_make_regions()
	_pick_spawn()
	_make_distance()
	_assign_biomes()
	_make_levels()
	_make_ridges()
	_make_rivers()
	_place_pois()
	if kind == "medieval":   # the sci-fi world has no caves or dungeons yet
		_place_caves()
		_place_dungeons()


# ================================================================ helpers
static func _noise(s: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	return n


func idx(x: int, y: int) -> int:
	return y * cw + x


func cin(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < cw and y < ch


const N8 := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const N4 := [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]


func tier_of(b: int) -> int:
	return int(Defs.biome(b).tier)


# ================================================================ 1. island
func _make_island() -> void:
	land.resize(cw * ch)
	var n := _noise(seed, 0.03, 4)
	var off := Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
	for y in ch:
		for x in cw:
			var nx := (x + 0.5) / cw * 2.0 - 1.0 + off.x
			var ny := (y + 0.5) / ch * 2.0 - 1.0 + off.y
			var edge := sqrt(nx * nx + ny * ny) * 0.7 + maxf(absf(nx), absf(ny)) * 0.3
			var v := n.get_noise_2d(x, y) * 0.7 + 0.5 - smoothstep(0.62, 1.04, edge) * 1.35
			land[idx(x, y)] = 1 if v > 0.0 and x > 1 and y > 1 and x < cw - 2 and y < ch - 2 else 0
	# keep only the biggest landmass
	var comp := PackedInt32Array()
	comp.resize(cw * ch)
	comp.fill(-1)
	var best_id := -1
	var best_size := 0
	var cid := 0
	for i in cw * ch:
		if land[i] == 0 or comp[i] >= 0:
			continue
		var size := _flood(i, comp, cid, func(j): return land[j] == 1)
		if size > best_size:
			best_size = size
			best_id = cid
		cid += 1
	for i in cw * ch:
		if land[i] == 1 and comp[i] != best_id:
			land[i] = 0
	# fill enclosed water (lakes come from fine noise instead)
	comp.fill(-1)
	var queue: Array[int] = []
	for x in cw:
		for y in [0, ch - 1]:
			queue.append(idx(x, y))
	for y in ch:
		for x in [0, cw - 1]:
			queue.append(idx(x, y))
	for q in queue:
		comp[q] = 0
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var p := Vector2i(i % cw, i / cw)
		for d in N4:
			var nb: Vector2i = p + d
			if cin(nb.x, nb.y):
				var j := idx(nb.x, nb.y)
				if comp[j] < 0 and land[j] == 0:
					comp[j] = 0
					queue.append(j)
	for i in cw * ch:
		if land[i] == 0 and comp[i] < 0:
			land[i] = 1


func _flood(start: int, comp: PackedInt32Array, cid: int, ok: Callable) -> int:
	var stack: Array[int] = [start]
	comp[start] = cid
	var size := 0
	while not stack.is_empty():
		var i: int = stack.pop_back()
		size += 1
		var p := Vector2i(i % cw, i / cw)
		for d in N4:
			var nb: Vector2i = p + d
			if cin(nb.x, nb.y):
				var j := idx(nb.x, nb.y)
				if comp[j] < 0 and ok.call(j):
					comp[j] = cid
					stack.append(j)
	return size


# ================================================================ 2. coast distance
func _make_coast_distance() -> void:
	coastd.resize(cw * ch)
	coastd.fill(9999.0)
	var queue: Array[int] = []
	for i in cw * ch:
		if land[i] == 0:
			coastd[i] = 0.0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var p := Vector2i(i % cw, i / cw)
		for d in N8:
			var nb: Vector2i = p + d
			if cin(nb.x, nb.y):
				var j := idx(nb.x, nb.y)
				var nd := coastd[i] + (1.41 if d.x != 0 and d.y != 0 else 1.0)
				if nd < coastd[j] - 0.01:
					coastd[j] = nd
					queue.append(j)


# ================================================================ 3. regions
func _make_regions() -> void:
	var centers: Array[Vector2i] = []
	var R := 16.0
	var cells: Array[int] = []
	for i in cw * ch:
		if land[i] == 1:
			cells.append(i)
	for attempt in 4000:
		var i: int = cells[rng.randi() % cells.size()]
		var p := Vector2i(i % cw, i / cw)
		var ok := true
		for c in centers:
			if Vector2(c - p).length() < R:
				ok = false
				break
		if ok:
			centers.append(p)
	# bucket centers for a fast nearest lookup
	var bs := int(R)
	var buckets := {}
	for k in centers.size():
		var b := centers[k] / bs
		if not buckets.has(b):
			buckets[b] = []
		buckets[b].append(k)
	region.resize(cw * ch)
	region.fill(-1)
	var warp_x := _noise(seed + 7, 0.06, 2)
	var warp_y := _noise(seed + 8, 0.06, 2)
	for i in cells:
		var p := Vector2(i % cw, i / cw)
		var q := p + Vector2(warp_x.get_noise_2d(p.x, p.y), warp_y.get_noise_2d(p.x, p.y)) * 9.0
		var bq := Vector2i(int(q.x) / bs, int(q.y) / bs)
		var best := -1
		var bd := 1e9
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				for k in buckets.get(bq + Vector2i(dx, dy), []):
					var d := q.distance_squared_to(Vector2(centers[k]))
					if d < bd:
						bd = d
						best = k
		if best < 0:  # fallback: brute force
			for k in centers.size():
				var d := q.distance_squared_to(Vector2(centers[k]))
				if d < bd:
					bd = d
					best = k
		region[i] = best
	regions.clear()
	for k in centers.size():
		regions.append({"center": centers[k], "area": 0, "coastal": false, "avg": 0.0, "biome": Defs.B_FOREST, "tier": 1, "nb": {}})
	for y in ch:
		for x in cw:
			var r := region[idx(x, y)]
			if r < 0:
				continue
			regions[r].area += 1
			if coastd[idx(x, y)] <= 1.5:
				regions[r].coastal = true
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				if cin(x + d.x, y + d.y):
					var r2 := region[idx(x + d.x, y + d.y)]
					if r2 >= 0 and r2 != r:
						regions[r].nb[r2] = true
						regions[r2].nb[r] = true


# ================================================================ 4. spawn
func _pick_spawn() -> void:
	var coastal: Array[int] = []
	for k in regions.size():
		if regions[k].coastal and regions[k].area > 40:
			coastal.append(k)
	var sr: int = coastal[rng.randi() % coastal.size()]
	regions[sr]["spawn"] = true
	# a cell inside the spawn region ~3 coarse cells from the ocean (forest edge, beach nearby)
	var best: Vector2i = regions[sr].center
	var bd := 1e9
	for y in ch:
		for x in cw:
			var i := idx(x, y)
			if region[i] == sr:
				var score := absf(coastd[i] - 3.2) * 10.0 + Vector2(x, y).distance_to(Vector2(regions[sr].center)) * 0.3
				if score < bd:
					bd = score
					best = Vector2i(x, y)
	spawn_coarse = best
	spawn_cell = best * SCALE + Vector2i(SCALE / 2, SCALE / 2)


# ================================================================ 5. walking distance
func _make_distance() -> void:
	# Dial's algorithm (bucketed Dijkstra), costs 10 straight / 14 diagonal
	var cost := PackedInt32Array()
	cost.resize(cw * ch)
	cost.fill(1 << 30)
	var buckets := {0: [idx(spawn_coarse.x, spawn_coarse.y)]}
	cost[idx(spawn_coarse.x, spawn_coarse.y)] = 0
	var cur := 0
	var maxc := 0
	var remaining := 1
	while remaining > 0:
		if not buckets.has(cur):
			cur += 1
			continue
		var list: Array = buckets[cur]
		buckets.erase(cur)
		remaining -= list.size()
		for i in list:
			if cost[i] != cur:
				continue
			maxc = maxi(maxc, cur)
			var p := Vector2i(i % cw, i / cw)
			for d in N8:
				var nb: Vector2i = p + d
				if not cin(nb.x, nb.y):
					continue
				var j := idx(nb.x, nb.y)
				if land[j] == 0:
					continue
				var nc := cur + (14 if d.x != 0 and d.y != 0 else 10)
				if nc < cost[j]:
					cost[j] = nc
					if not buckets.has(nc):
						buckets[nc] = []
					buckets[nc].append(j)
					remaining += 1
		cur += 1
	dist.resize(cw * ch)
	for i in cw * ch:
		dist[i] = -1.0 if land[i] == 0 or cost[i] >= (1 << 30) else float(cost[i]) / maxc
	for r in regions:
		r.avg = 0.0
	for i in cw * ch:
		if region[i] >= 0:
			regions[region[i]].avg += dist[i]
	for r in regions:
		r.avg /= maxf(1.0, r.area)


# ================================================================ 6. biomes
func _assign_biomes() -> void:
	# tiers by area quantiles of walking distance -> same proportions every run
	var order: Array = range(regions.size())
	order.sort_custom(func(a, b): return regions[a].avg < regions[b].avg)
	if kind == "scifi":
		_assign_scifi_biomes(order)
		return
	var total := 0
	for r in regions:
		total += r.area
	var acc := 0
	for k in order:
		var frac := float(acc) / total
		regions[k].tier = 1 if frac < 0.30 else (2 if frac < 0.70 else 3)
		acc += regions[k].area
	# volcano: grow from the farthest region until ~9% of the land
	var far: int = order[order.size() - 1]
	var vol := {far: true}
	var vol_area: int = regions[far].area
	while vol_area < total * 0.09:
		var best := -1
		var bavg := -1.0
		for v in vol:
			for nb in regions[v].nb:
				if not vol.has(nb) and regions[nb].avg > bavg:
					bavg = regions[nb].avg
					best = nb
		if best < 0:
			break
		vol[best] = true
		vol_area += regions[best].area
	for k in regions.size():
		var r: Dictionary = regions[k]
		if vol.has(k):
			r.tier = 4
			r.biome = Defs.B_VOLCANO
		elif r.tier == 3:
			r.biome = Defs.B_HILLS
		elif r.tier == 1:
			r.biome = Defs.B_FOREST
	volcano_center = regions[far].center * SCALE + Vector2i(4, 4)
	# beaches: the coastal neighbour of the spawn region + one more coastal tier-1 region
	var sr := -1
	for k in regions.size():
		if regions[k].has("spawn"):
			sr = k
	var beach_count := 0
	for nb in regions[sr].nb:
		if regions[nb].coastal and regions[nb].tier == 1 and beach_count == 0:
			regions[nb].biome = Defs.B_BEACH
			beach_count += 1
	for k in order:
		if beach_count >= 2 + rng.randi() % 2:
			break
		if k != sr and regions[k].coastal and regions[k].tier == 1 and regions[k].biome == Defs.B_FOREST and rng.randf() < 0.5:
			regions[k].biome = Defs.B_BEACH
			beach_count += 1
	# tier 2: 3-5 anchors spread apart, each grows into its neighbours
	var t2: Array = []
	for k in regions.size():
		if regions[k].tier == 2:
			t2.append(k)
	var anchors: Array = [t2[rng.randi() % t2.size()]]
	var n_anchor := 3 + rng.randi() % 3
	while anchors.size() < mini(n_anchor, t2.size()):
		var best := -1
		var bd := -1.0
		for k in t2:
			var md := 1e9
			for a in anchors:
				md = minf(md, Vector2(regions[k].center).distance_to(Vector2(regions[a].center)))
			if md > bd:
				bd = md
				best = k
		anchors.append(best)
	var kinds := [Defs.B_JUNGLE, Defs.B_DESERT, Defs.B_SNOW]
	kinds.shuffle()
	for a in anchors.size():
		regions[anchors[a]].biome = kinds[a] if a < 3 else kinds[rng.randi() % 3]
	var assigned := {}
	var queue: Array = []
	for a in anchors:
		assigned[a] = true
		queue.append(a)
	var head := 0
	while head < queue.size():
		var k: int = queue[head]
		head += 1
		var nbs: Array = regions[k].nb.keys()
		nbs.shuffle()
		for nb in nbs:
			if regions[nb].tier == 2 and not assigned.has(nb):
				assigned[nb] = true
				regions[nb].biome = regions[k].biome
				queue.append(nb)
	for k in t2:  # tier-2 islands not connected through tier 2: nearest anchor
		if not assigned.has(k):
			var best: int = anchors[0]
			for a in anchors:
				if Vector2(regions[k].center).distance_to(Vector2(regions[a].center)) < Vector2(regions[k].center).distance_to(Vector2(regions[best].center)):
					best = a
			regions[k].biome = regions[best].biome
	# snow never touches desert: the desert side turns into jungle
	for pass_i in 4:
		for k in t2:
			if regions[k].biome != Defs.B_DESERT:
				continue
			for nb in regions[k].nb:
				if regions[nb].biome == Defs.B_SNOW:
					regions[k].biome = Defs.B_JUNGLE
					break
	biome.resize(cw * ch)
	for i in cw * ch:
		biome[i] = Defs.B_OCEAN if region[i] < 0 else regions[region[i]].biome


func _assign_scifi_biomes(order: Array) -> void:
	## Sci-fi early game: the Ruined Colony around the spawn (28% of the land: you reach the
	## Xeno Wilds soon), the Xeno Wilds beyond it.
	var total := 0
	for r in regions:
		total += r.area
	var acc := 0
	for k in order:
		var frac := float(acc) / total
		regions[k].tier = 1
		regions[k].biome = Defs.B_COLONY if frac < 0.28 else Defs.B_XENO
		acc += regions[k].area
	volcano_center = regions[order[order.size() - 1]].center * SCALE + Vector2i(4, 4)
	biome.resize(cw * ch)
	for i in cw * ch:
		biome[i] = Defs.B_OCEAN if region[i] < 0 else regions[region[i]].biome


# ================================================================ 7. levels
func _make_levels() -> void:
	# smooth inside each tier: map that tier's distance range onto its level range
	var dmin := {}
	var dmax := {}
	for i in cw * ch:
		if land[i] == 1:
			var t := _level_group(biome[i])
			dmin[t] = minf(dmin.get(t, 1e9), dist[i])
			dmax[t] = maxf(dmax.get(t, -1e9), dist[i])
	level.resize(cw * ch)
	for i in cw * ch:
		if land[i] == 0:
			level[i] = 0.0
			continue
		var t := _level_group(biome[i])
		var k := clampf((dist[i] - dmin[t]) / maxf(0.001, dmax[t] - dmin[t]), 0.0, 1.0)
		if biome[i] == Defs.B_XENO:   # sci-fi danger climbs fast: the wilds top out halfway out,
			k = minf(1.0, k * 2.0)
		elif biome[i] == Defs.B_COLONY:   # the colony's toughest part well before its edge
			k = minf(1.0, k * 1.3)
		var lr: Vector2 = Defs.level_range(biome[i])
		level[i] = lerpf(lr.x, lr.y, k)


func _level_group(b: int) -> int:
	## Biomes with their own level range (sci-fi) spread their levels on their own; others by tier.
	return 100 + b if Defs.biome(b).has("levels") else tier_of(b)


# ================================================================ 8. ridges
func _make_ridges() -> void:
	ridge.resize(cw * ch)
	var n := _noise(seed + 30, 0.045, 3)
	for y in ch:
		for x in cw:
			var i := idx(x, y)
			if land[i] == 0 or coastd[i] < 1.5:
				continue
			if Vector2(x, y).distance_to(Vector2(spawn_coarse)) < 8.0:
				continue
			var thr: float = float(Defs.biome(biome[i]).get("ridge", {1: 9.0, 2: 0.93, 3: 0.86, 4: 0.9}[tier_of(biome[i])]))
			if biome[i] == Defs.B_JUNGLE:
				thr = 0.96
			if 1.0 - absf(n.get_noise_2d(x, y)) > thr:
				ridge[i] = 1
	# repair: knock holes in ridges until every non-ridge land cell is reachable
	for it in 60:
		var reach := PackedInt32Array()
		reach.resize(cw * ch)
		reach.fill(-1)
		_flood(idx(spawn_coarse.x, spawn_coarse.y), reach, 1, func(j): return land[j] == 1 and ridge[j] == 0)
		var cut := 0
		var any_unreached := false
		for y in ch:
			for x in cw:
				var i := idx(x, y)
				if ridge[i] == 0 or land[i] == 0:
					if land[i] == 1 and ridge[i] == 0 and reach[i] < 0:
						any_unreached = true
					continue
				var touches_in := false
				var touches_out := false
				for d in N4:
					var nb: Vector2i = Vector2i(x, y) + d
					if cin(nb.x, nb.y):
						var j := idx(nb.x, nb.y)
						if land[j] == 1 and ridge[j] == 0:
							if reach[j] >= 0:
								touches_in = true
							else:
								touches_out = true
				if touches_in and touches_out and rng.randf() < 0.5:
					ridge[i] = 0
					cut += 1
		if not any_unreached:
			break
		if cut == 0:  # stuck: open a ridge cell next to the reachable area at random
			for y in ch:
				for x in cw:
					var i := idx(x, y)
					if ridge[i] == 1:
						for d in N4:
							var nb: Vector2i = Vector2i(x, y) + d
							if cin(nb.x, nb.y) and reach[idx(nb.x, nb.y)] >= 0:
								ridge[i] = 0


# ================================================================ 9. rivers
func _make_rivers() -> void:
	rivers.clear()
	var want := 3 + rng.randi() % 3
	for attempt in 60:
		if rivers.size() >= want:
			break
		var x := rng.randi() % cw
		var y := rng.randi() % ch
		var i := idx(x, y)
		if land[i] == 0 or coastd[i] < 7.0 or ridge[i] == 1 or biome[i] == Defs.B_VOLCANO:
			continue
		var path: Array[Vector2i] = [Vector2i(x, y)]
		var visited := {Vector2i(x, y): true}
		var p := Vector2i(x, y)
		var ok := false
		for step in 260:
			var best := Vector2i(-1, -1)
			var bs := 1e9
			for d in N8:
				var nb: Vector2i = p + d
				if not cin(nb.x, nb.y) or visited.has(nb):
					continue
				var j := idx(nb.x, nb.y)
				if ridge[j] == 1 or biome[j] == Defs.B_VOLCANO:
					continue
				var s := coastd[j] + rng.randf() * 1.3
				if s < bs:
					bs = s
					best = nb
			if best.x < 0:
				break
			p = best
			visited[p] = true
			path.append(p)
			if land[idx(p.x, p.y)] == 0:
				ok = true
				break
		if not ok or path.size() < 12:
			continue
		var pts := PackedVector2Array()
		for c in path:
			pts.append(Vector2(c * SCALE) + Vector2(4, 4) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))
		rivers.append(pts)


# ================================================================ 10. structures
func _habitat_at(cell: Vector2i) -> Dictionary:
	## Same idea as the fine-level painter: is this spot near water, in dense trees, open?
	var tags := {}
	var nf := n_forest.get_noise_2d(cell.x, cell.y)
	if nf > 0.15:
		tags["dense"] = true
	elif nf < -0.05:
		tags["open"] = true
	for d in [Vector2i(0, 0), Vector2i(6, 0), Vector2i(-6, 0), Vector2i(0, 6), Vector2i(0, -6)]:
		if n_lake.get_noise_2d(cell.x + d.x, cell.y + d.y) > 0.56:
			tags["water"] = true
	if _near_river(Vector2(cell), 8.0):
		tags["water"] = true
	return tags


func _near_river(p: Vector2, r: float) -> bool:
	for pts in rivers:
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
			if p.distance_to(a + ab * t) < r:
				return true
	return false


func _lake_at(c: Vector2i) -> bool:
	return n_lake.get_noise_2d(c.x, c.y) > 0.5 or _near_river(Vector2(c), 3.5)


const GUARANTEED := {   # [structure, how many] placed first, so every world has them
	"medieval": [["castle_ruins", 1], ["bandit_fort", 1], ["goblin_stronghold", 1], ["witch_hut", 1], ["gorehorn_wallow", 1],
		["greymane_den", 1], ["watch_fort", 2], ["old_mine", 1]],
	"scifi": [["military_base", 3], ["research_station", 3], ["hive_citadel", 2], ["raider_fortress", 1], ["mech_graveyard", 1],
		["stalker_den", 1], ["fungal_heart", 1], ["comms_relay", 2]],
}


func _place_pois() -> void:
	pois.clear()
	poi_chunks.clear()
	var srng := RandomNumberGenerator.new()
	srng.seed = seed * 7 + 3
	if kind == "medieval":
		_add_poi("dragon_lair", volcano_center, srng)
		_place_troll_bridges(srng)
	# something to discover right away, a short walk from spawn
	for attempt in (40 if kind == "medieval" else 0):
		var a := srng.randf() * TAU
		var c := spawn_cell + Vector2i((Vector2.from_angle(a) * srng.randf_range(15.0, 22.0)).round())
		var ci := coarse_index_at(Vector2(c))
		if land[ci] == 1 and biome[ci] == Defs.B_FOREST and ridge[ci] == 0 and not _lake_at(c) and bilinear(coastd, Vector2(c)) > 1.4:
			_add_poi(["well", "shrine", "stone_circle"][srng.randi() % 3], c, srng)
			break
	# land cells per biome (coarse) and a budget for each biome
	var by_biome := {}
	for i in cw * ch:
		if land[i] == 1 and ridge[i] == 0 and coastd[i] >= 1.5:
			if not by_biome.has(biome[i]):
				by_biome[biome[i]] = []
			by_biome[biome[i]].append(i)
	var counts_by_type := {}
	# big bases and champion lairs: always a few of each (the random pick could skip them)
	for g in GUARANTEED.get(kind, []):
		var d: Dictionary = Structures.DEFS[g[0]]
		for b in d.biomes:
			var cells: Array = by_biome.get(b, [])
			var n := 0
			for attempt in 600:
				if n >= int(g[1]) or cells.is_empty():
					break
				var i: int = cells[srng.randi() % cells.size()]
				var cell := Vector2i(i % cw, i / cw) * SCALE + Vector2i(SCALE / 2, SCALE / 2)
				var lvl := bilinear(level, Vector2(cell))
				if lvl < d.lvl[0] or lvl > d.lvl[1] or _lake_at(cell) or Vector2(cell).distance_to(Vector2(spawn_cell)) < 40.0:
					continue
				if not _spacing_ok(g[0], cell):
					continue
				_add_poi(g[0], cell, srng)
				counts_by_type[g[0]] = counts_by_type.get(g[0], 0) + 1
				n += 1
	for b in by_biome:
		var cells: Array = by_biome[b]
		var budget := cells.size() / (40 if b in [Defs.B_FOREST, Defs.B_COLONY] else (60 if b == Defs.B_XENO else 200))
		var placed := 0
		for attempt in budget * 25:
			if placed >= budget:
				break
			var i: int = cells[srng.randi() % cells.size()]
			var cell := Vector2i(i % cw, i / cw) * SCALE + Vector2i(srng.randi_range(0, SCALE - 1), srng.randi_range(0, SCALE - 1))
			if Vector2(cell).distance_to(Vector2(spawn_cell)) < 14.0 or _lake_at(cell):
				continue
			var lvl := bilinear(level, Vector2(cell))
			var tags := _habitat_at(cell)
			# choose a structure that fits here; types already used a lot get rarer -> variety
			var options := []
			var total := 0.0
			for t in Structures.DEFS:
				var d: Dictionary = Structures.DEFS[t]
				if not b in d.biomes or lvl < d.lvl[0] or lvl > d.lvl[1]:
					continue
				if d.has("need") and not tags.has(d.need):
					continue
				var wgt: float = float(d.rarity) / (1.0 + counts_by_type.get(t, 0) * 1.2)
				options.append([t, wgt])
				total += wgt
			if options.is_empty():
				continue
			var r := srng.randf() * total
			var pick: String = options[0][0]
			for o in options:
				r -= o[1]
				if r <= 0.0:
					pick = o[0]
					break
			if not _spacing_ok(pick, cell):
				continue
			_add_poi(pick, cell, srng)
			counts_by_type[pick] = counts_by_type.get(pick, 0) + 1
			placed += 1
	_make_trails(srng)


func _spacing_ok(type: String, cell: Vector2i) -> bool:
	var sp := float(Structures.DEFS[type].get("spacing", 40))
	for q in pois:
		var other := float(Structures.DEFS[q.type].get("spacing", 40))
		var need := maxf(sp, other)
		if q.type == type:
			need = maxf(need * 2.0, 55.0)  # the same kind never shows up close together
		if Vector2(q.cell).distance_to(Vector2(cell)) < need:
			return false
	return true


func _add_poi(type: String, cell: Vector2i, srng: RandomNumberGenerator) -> Dictionary:
	var built := Structures.build(type, srng)
	var d: Dictionary = Structures.DEFS[type]
	var poi := {"type": type, "cell": cell, "biome": biome[coarse_index_at(Vector2(cell))],
		"level": bilinear(level, Vector2(cell)), "cells": built.cells,
		"core": (cell + built.core) if built.core != null else null, "seed": srng.randi()}
	pois.append(poi)
	_bucket_poi(pois.size() - 1)
	return poi


func _bucket_poi(k: int) -> void:
	var poi: Dictionary = pois[k]
	var lo := Vector2i(999999, 999999)
	var hi := Vector2i(-999999, -999999)
	for off in poi.cells:
		lo = Vector2i(mini(lo.x, off.x), mini(lo.y, off.y))
		hi = Vector2i(maxi(hi.x, off.x), maxi(hi.y, off.y))
	var c: Vector2i = poi.cell
	for cy in range(floori((c.y + lo.y) / 32.0), floori((c.y + hi.y) / 32.0) + 1):
		for cx in range(floori((c.x + lo.x) / 32.0), floori((c.x + hi.x) / 32.0) + 1):
			var key := Vector2i(cx, cy)
			if not poi_chunks.has(key):
				poi_chunks[key] = []
			poi_chunks[key].append(k)


func _place_troll_bridges(srng: RandomNumberGenerator) -> void:
	## Trolls live under bridges: a bridge over a deep-forest river.
	var spots := []
	for pts in rivers:
		for i in range(2, pts.size() - 2):
			var c := Vector2i(pts[i])
			var ci := coarse_index_at(Vector2(c))
			if biome[ci] == Defs.B_FOREST and level[ci] >= 16.0:
				spots.append([c, pts[i + 1] - pts[i - 1]])
	spots.shuffle()
	var placed := 0
	for s in spots:
		if placed >= 2:
			break
		var c: Vector2i = s[0]
		var ok := true
		for q in pois:
			if Vector2(q.cell).distance_to(Vector2(c)) < 80.0:
				ok = false
		if not ok:
			continue
		var flow: Vector2 = s[1].normalized()
		var across := flow.orthogonal()
		var cells := {}
		for t in range(-5, 6):
			for wv in range(-1, 2):
				var o := Vector2i((across * t + flow * wv).round())
				cells[o] = [Defs.G_BRIDGE if absi(t) <= 3 else -1, 0]
		for k in 4:
			var o := Vector2i((across * srng.randf_range(-6, 6) + flow * srng.randf_range(2, 4) * (1 if k % 2 else -1)).round())
			cells[o] = [-1, Defs.O_BONES]
		pois.append({"type": "troll_bridge", "cell": c, "biome": Defs.B_FOREST, "level": bilinear(level, Vector2(c)),
			"cells": cells, "core": null, "seed": srng.randi(), "bridge": true})
		_bucket_poi(pois.size() - 1)
		placed += 1


func _make_trails(srng: RandomNumberGenerator) -> void:
	## Faint dirt paths linking the spawn and places people would walk between.
	trails.clear()
	trail_chunks.clear()
	var nodes: Array[Vector2] = [Vector2(spawn_cell)]
	for q in pois:
		if Structures.DEFS.get(q.type, {}).get("trail", false) and q.biome in [Defs.B_FOREST, Defs.B_BEACH]:
			nodes.append(Vector2(q.cell))
	# minimum spanning tree (Prim), plus a few extra links so there are loops / choices
	var in_tree := {0: true}
	var edges := []
	while in_tree.size() < nodes.size():
		var best := [-1, -1, 1e9]
		for a in in_tree:
			for b in nodes.size():
				if not in_tree.has(b):
					var d := nodes[a].distance_to(nodes[b])
					if d < best[2]:
						best = [a, b, d]
		in_tree[best[1]] = true
		if best[2] < 170.0 or best[0] == 0:
			edges.append([best[0], best[1]])
	for a in nodes.size():
		for b in range(a + 1, nodes.size()):
			var d := nodes[a].distance_to(nodes[b])
			if d < 85.0 and srng.randf() < 0.3:
				edges.append([a, b])
	for e in edges:
		var a: Vector2 = nodes[e[0]]
		var b: Vector2 = nodes[e[1]]
		var pts := [a]
		var n := maxi(2, int(a.distance_to(b) / 25.0))
		for k in range(1, n):
			var p := a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * srng.randf_range(-7.0, 7.0)
			pts.append(p)
		pts.append(b)
		for k in range(pts.size() - 1):
			var seg := [pts[k], pts[k + 1]]
			trails.append(seg)
			var bb := Rect2(seg[0], Vector2.ZERO).expand(seg[1]).grow(3.0)
			for cy in range(floori(bb.position.y / 32.0), floori(bb.end.y / 32.0) + 1):
				for cx in range(floori(bb.position.x / 32.0), floori(bb.end.x / 32.0) + 1):
					var key := Vector2i(cx, cy)
					if not trail_chunks.has(key):
						trail_chunks[key] = []
					trail_chunks[key].append(trails.size() - 1)


# ================================================================ 11. caves
func _place_caves() -> void:
	caves.clear()
	var edge: Array[int] = []    # end of tier 1, touching tier 2
	var inner: Array[int] = []   # inside tier-2 biomes
	for y in ch:
		for x in cw:
			var i := idx(x, y)
			if land[i] == 0 or ridge[i] == 1 or coastd[i] < 2.0:
				continue
			var t := tier_of(biome[i])
			if t == 1:
				for d in N8:
					var nb: Vector2i = Vector2i(x, y) + d
					if cin(nb.x, nb.y) and land[idx(nb.x, nb.y)] == 1 and tier_of(biome[idx(nb.x, nb.y)]) == 2:
						edge.append(i)
						break
			elif t == 2:
				inner.append(i)
	edge.shuffle()
	inner.shuffle()
	var want_edge := 4 + rng.randi() % 2     # was 3-4
	var want_inner := 6 + rng.randi() % 3    # was 4-6
	for list_want in [[edge, want_edge], [inner, want_inner]]:
		var placed := 0
		for i in list_want[0]:
			if placed >= list_want[1] or caves.size() >= CAVE_COLS * 4:
				break
			var cell := Vector2i(i % cw, i / cw) * SCALE + Vector2i(4, 4)
			var ok := true
			for c in caves:
				if Vector2(c.entrance).distance_to(Vector2(cell)) < 14.0 * SCALE:
					ok = false
			for q in pois:
				if Vector2(q.cell).distance_to(Vector2(cell)) < 4.0 * SCALE:
					ok = false
			if not ok:
				continue
			var id := caves.size()
			caves.append({
				"id": id, "entrance": cell, "level": clampf(level[i] + 6.0, 25.0, 50.0), "biome": biome[i],
				"origin": Vector2i(W + 64 + (id % CAVE_COLS) * CAVE_STRIDE, 32 + (id / CAVE_COLS) * CAVE_STRIDE),
			})
			placed += 1


# ================================================================ 12. dungeons
func _place_dungeons() -> void:
	## Forest dungeons: 6 small, 3 medium, 1 large. Bigger ones sit deeper in the forest.
	dungeons.clear()
	var cands: Array[int] = []
	for y in ch:
		for x in cw:
			var i := idx(x, y)
			if land[i] == 1 and ridge[i] == 0 and coastd[i] >= 2.0 and biome[i] == Defs.B_FOREST and level[i] >= 6.0:
				cands.append(i)
	for k in range(cands.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t := cands[k]
		cands[k] = cands[j]
		cands[j] = t
	var themes := ["kobold", "crypt", "fungal"]
	for k in range(themes.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t: String = themes[k]
		themes[k] = themes[j]
		themes[j] = t
	var ti := 0
	for size in ["large", "medium", "medium", "medium", "small", "small", "small", "small", "small", "small"]:
		# small ones show up early (forest level 8+), bigger ones deeper in; fall back lower if there's no room
		var min_lvl: float = {"large": 16.0, "medium": 12.0, "small": 8.0}[size]
		var placed := false
		# small dungeons try the early forest (up to level 14) first, so some are close to home
		var max_lvl: float = 14.0 if size == "small" else 99.0
		for lv in [min_lvl, min_lvl - 3.0, 6.0]:
			for spacing in [9.0, 7.0, 5.0, 3.0]:
				for i in cands:
					if level[i] < lv or (level[i] > max_lvl and lv == min_lvl):
						continue
					var cell := Vector2i(i % cw, i / cw) * SCALE + Vector2i(4, 4)
					if Vector2(cell).distance_to(Vector2(spawn_cell)) < 10.0 * SCALE:
						continue
					var ok := true
					for d in dungeons:
						if Vector2(d.entrance).distance_to(Vector2(cell)) < spacing * SCALE:
							ok = false
					for c in caves:
						if Vector2(c.entrance).distance_to(Vector2(cell)) < 5.0 * SCALE:
							ok = false
					for q in pois:
						if Vector2(q.cell).distance_to(Vector2(cell)) < 3.0 * SCALE:
							ok = false
					if not ok:
						continue
					var id := dungeons.size()
					var sz: Dictionary = Dungeons.SIZES[size]
					var theme: String = "keep" if size == "large" else themes[ti % themes.size()]
					if size != "large":
						ti += 1
					dungeons.append({"id": id, "entrance": cell, "size": size, "theme": theme,
						"level": rng.randi_range(int(sz.levels[0]), int(sz.levels[1])),
						"origin": Vector2i(dungeon_x0 + (id % DUNGEON_COLS) * Dungeons.STRIDE, 32 + (id / DUNGEON_COLS) * Dungeons.STRIDE)})
					placed = true
					break
				if placed:
					break
			if placed:
				break


func dungeon_at(cell: Vector2i) -> Dictionary:
	if cell.x < dungeon_x0 - 8:
		return {}
	for d in dungeons:
		var o: Vector2i = d.origin
		var S: int = Dungeons.SIZES[d.size].box
		if cell.x >= o.x - 4 and cell.y >= o.y - 4 and cell.x < o.x + S + 4 and cell.y < o.y + S + 4:
			return d
	return {}


func dungeon_for_entrance(cell: Vector2i) -> Dictionary:
	for d in dungeons:
		if d.entrance == cell:
			return d
	return {}


# ================================================================ fine-level lookups
func warp(x: float, y: float) -> Vector2:
	# big slow wobble + small fast wobble, so borders curve AND fray instead of stair-stepping
	return Vector2(x + n_warp_x.get_noise_2d(x, y) * 14.0 + n_edge_x.get_noise_2d(x, y) * 5.0,
		y + n_warp_y.get_noise_2d(x, y) * 14.0 + n_edge_y.get_noise_2d(x, y) * 5.0)


func coarse_index_at(p: Vector2) -> int:
	var cx := clampi(int(p.x / SCALE), 0, cw - 1)
	var cy := clampi(int(p.y / SCALE), 0, ch - 1)
	return idx(cx, cy)


func bilinear(arr: PackedFloat32Array, p: Vector2) -> float:
	var fx := p.x / SCALE - 0.5
	var fy := p.y / SCALE - 0.5
	var x0 := clampi(int(floor(fx)), 0, cw - 1)
	var y0 := clampi(int(floor(fy)), 0, ch - 1)
	var x1 := mini(x0 + 1, cw - 1)
	var y1 := mini(y0 + 1, ch - 1)
	var tx := clampf(fx - x0, 0.0, 1.0)
	var ty := clampf(fy - y0, 0.0, 1.0)
	var a := lerpf(arr[idx(x0, y0)], arr[idx(x1, y0)], tx)
	var b := lerpf(arr[idx(x0, y1)], arr[idx(x1, y1)], tx)
	return lerpf(a, b, ty)


func level_at(cell: Vector2i) -> int:
	if cell.x >= W:
		var dg := dungeon_at(cell)
		if not dg.is_empty():
			return int(dg.level)
		var c := cave_at(cell)
		return int(c.level) if not c.is_empty() else 30
	return maxi(1, roundi(bilinear(level, Vector2(cell) + Vector2(0.5, 0.5))))


func cave_at(cell: Vector2i) -> Dictionary:
	for c in caves:
		var o: Vector2i = c.origin
		if cell.x >= o.x - 8 and cell.y >= o.y - 8 and cell.x < o.x + CAVE_SIZE + 8 and cell.y < o.y + CAVE_SIZE + 8:
			return c
	return {}


func cave_for_entrance(cell: Vector2i) -> Dictionary:
	for c in caves:
		if c.entrance == cell:
			return c
	return {}
