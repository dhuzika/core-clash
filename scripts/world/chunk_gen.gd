class_name ChunkGen
## Fills in one 32x32 chunk from the WorldLayout: ground, objects and biome for
## every tile. Deterministic: the same seed + chunk always gives the same result,
## so chunks can be generated in any order, only when needed.

const CHUNK := 32

# ---------------------------------------------------------------- hashing
static func rand01(x: int, y: int, salt: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFF) / float(0xFFFFF)


# ---------------------------------------------------------------- main entry
static func generate(L: WorldLayout, cx: int, cy: int) -> Dictionary:
	var g := PackedByteArray()
	var o := PackedByteArray()
	var b := PackedByteArray()
	g.resize(CHUNK * CHUNK)
	o.resize(CHUNK * CHUNK)
	b.resize(CHUNK * CHUNK)
	var x0 := cx * CHUNK
	var y0 := cy * CHUNK
	if x0 >= L.W:
		_gen_cave_chunk(L, x0, y0, g, o, b)
		return {"g": g, "o": o, "b": b}
	var segs := _river_segments_near(L, Rect2(x0 - 8, y0 - 8, CHUNK + 16, CHUNK + 16))
	for ly in CHUNK:
		for lx in CHUNK:
			var x := x0 + lx
			var y := y0 + ly
			var i := ly * CHUNK + lx
			var res := _cell(L, x, y, segs)
			g[i] = res[0]
			o[i] = res[1]
			b[i] = res[2]
	_stamp_structures(L, x0, y0, g, o, b)
	return {"g": g, "o": o, "b": b}


static func _cell(L: WorldLayout, x: int, y: int, segs: Array) -> Array:
	if x < 0 or y < 0 or x >= L.W or y >= L.H:
		return [Defs.G_WATER, 0, Defs.B_OCEAN]
	var wp := L.warp(x, y)
	var cdist := L.bilinear(L.coastd, wp) + L.n_detail.get_noise_2d(x, y) * 0.25
	if cdist < 0.55:
		return [Defs.G_SHALLOW if cdist > 0.42 else Defs.G_WATER, 0, Defs.B_OCEAN]
	var ci := L.coarse_index_at(wp)
	var bio := L.biome[ci]
	if bio == Defs.B_OCEAN:
		bio = Defs.B_BEACH if L.kind == "medieval" else Defs.B_COLONY
	var shore := (cdist - 0.55) * WorldLayout.SCALE  # tiles from the sea, roughly
	var lvl := L.bilinear(L.level, Vector2(x, y))
	var t := int(Defs.biome(bio).tier)
	# a beach strip along every tier-1 coast (the sci-fi world gets grey sand instead, below)
	if t == 1 and L.kind == "medieval" and shore < 6.0 + L.n_beach.get_noise_2d(x, y) * 5.0:
		bio = Defs.B_BEACH
	var r := rand01(x, y, L.seed)
	var r2 := rand01(x, y, L.seed + 1)
	var nd := L.n_detail.get_noise_2d(x, y)
	var nl := L.n_lake.get_noise_2d(x, y)
	var nf := L.n_forest.get_noise_2d(x, y)
	var lr := Defs.level_range(bio)
	var k := clampf((lvl - lr.x) / maxf(1.0, lr.y - lr.x), 0.0, 1.0) if t > 0 else 0.0
	var res: Array

	# mountain ridges (impassable), with ragged edges
	if L.ridge[ci] == 1 and nd > -0.35:
		return [Defs.G_MOUNTAIN, 0, bio]

	match bio:
		Defs.B_BEACH:
			res = _beach(shore, r, r2, nd)
		Defs.B_FOREST:
			res = _forest(L, x, y, r, r2, nd, nl, nf, k)
		Defs.B_JUNGLE:
			res = _jungle(r, r2, nd, nl, nf, k, shore)
		Defs.B_DESERT:
			res = _desert(r, r2, nd, nl, k)
		Defs.B_SNOW:
			res = _snow(r, r2, nd, nl, nf, k)
		Defs.B_HILLS:
			res = _hills(r, r2, nd, nf, k, shore)
		Defs.B_VOLCANO:
			res = _volcano(L, x, y, r, r2, nd, nl, k)
		Defs.B_COLONY:
			res = _colony(r, r2, nd, nl, nf, k, shore, L.n_rock.get_noise_2d(x, y))
		Defs.B_XENO:
			res = _xeno(r, r2, nd, nl, nf, k, shore, L.n_rock.get_noise_2d(x, y))
		_:
			res = [Defs.G_GRASS, 0]

	# rivers: water with shallow fords every so often; frozen in snow
	if not segs.is_empty() and bio != Defs.B_VOLCANO:
		var rv := _river_at(Vector2(x, y), segs)
		if rv[0] < 2.2:
			var ford := fmod(rv[1], 46.0) < 6.0
			var bridge := ford and rand01(int(rv[1] / 46.0), 0, L.seed + 21) < 0.5 and bio in [Defs.B_FOREST, Defs.B_BEACH, Defs.B_JUNGLE]
			if bio == Defs.B_XENO or bio == Defs.B_COLONY:   # sci-fi rivers: glowing or toxic, with grey-sand fords
				return [Defs.G_GREY_SAND if ford else (Defs.G_XENO_POOL if bio == Defs.B_XENO else Defs.G_TOXIC_POOL), 0, bio]
			var gnd := Defs.G_ICE if bio == Defs.B_SNOW else (Defs.G_BRIDGE if bridge and fmod(rv[1], 46.0) < 1.6 else (Defs.G_SHALLOW if ford or rv[0] > 1.6 else Defs.G_WATER))
			return [gnd, 0, bio]
		elif rv[0] < 3.2 and res[1] != 0 and Defs.obj(res[1]).get("block", false):
			res[1] = 0  # keep river banks walkable
	res.append(bio)
	return res


# ---------------------------------------------------------------- biome painters
# each returns [ground, object]

static func _forest(L: WorldLayout, x: int, y: int, r: float, r2: float, nd: float, nl: float, nf: float, k: float) -> Array:
	# lakes, with reeds around them and lily pads in the shallows
	if nl > 0.62:
		return [Defs.G_WATER, 0]
	if nl > 0.56:
		return [Defs.G_SHALLOW, Defs.O_LILY if r < 0.12 else 0]
	if nl > 0.5:
		return [Defs.G_GRASS, Defs.O_REEDS if r < 0.3 else (Defs.O_FLOWERS2 if r < 0.34 else 0)]
	var g := Defs.G_DIRT if nd > 0.66 else Defs.G_GRASS
	# trees: one candidate per 2x2 block -> even spacing; grove noise decides how full the blocks are
	var bx := x >> 1
	var by := y >> 1
	var bh := rand01(bx, by, L.seed + 7)
	var chosen := Vector2i(bx * 2 + (int(bh * 4.0) & 1), by * 2 + ((int(bh * 4.0) >> 1) & 1))
	var p := clampf(0.06 + (nf + 0.1) * 1.4, 0.03, 0.95)
	var second := Vector2i(bx * 2 + 1 - (chosen.x - bx * 2), by * 2 + 1 - (chosen.y - by * 2))  # opposite corner
	var here := x == chosen.x and y == chosen.y and rand01(bx, by, L.seed + 8) < p
	if not here and x == second.x and y == second.y and p > 0.5:
		here = rand01(bx, by, L.seed + 9) < (p - 0.5) * 1.6  # dense groves fill up more
	if here:
		if nf > 0.35 and r2 < 0.05:
			return [g, Defs.O_OLD_OAK]
		if r2 < 0.12 + 0.4 * k:
			return [g, Defs.O_PINE]
		if r2 < 0.24 + 0.4 * k:
			return [g, Defs.O_BIRCH]
		if r2 < 0.40 + 0.4 * k:
			return [g, Defs.O_OAK_SMALL]
		return [g, Defs.O_TREE]
	var shade := nf > 0.12
	# rock fields: rocks gather in patches, with the ores
	if L.n_rock.get_noise_2d(x, y) > 0.42:
		if r < 0.035:
			return [g, Defs.O_MOSSY_ROCK if shade else Defs.O_ROCK]
		if r < 0.05:
			return [g, Defs.O_ROCK_CLUSTER]
		if r < 0.058 + 0.006 * k:
			return [g, Defs.O_COPPER_ROCK]
		if r < 0.062 + 0.006 * k and k > 0.4:
			return [g, Defs.O_IRON_ROCK]
		if r < 0.08:
			return [g, Defs.O_PEBBLES]
	if shade:  # under the trees: mushrooms, ferns, bushes, saplings, the odd fallen log
		if r < 0.018:
			return [g, Defs.O_MUSHROOM]
		if r < 0.07:
			return [g, Defs.O_FERN]
		if r < 0.085:
			return [g, Defs.O_BUSH]
		if r < 0.093:
			return [g, Defs.O_SAPLING]
		if r < 0.096 and nf > 0.3:
			return [g, Defs.O_FALLEN_LOG]
		return [g, 0]
	# meadows: flowers in patches, grass tufts, a few bushes and stones
	if L.n_flower.get_noise_2d(x, y) > 0.3:
		if r < 0.22:
			return [g, Defs.O_FLOWERS if r2 < 0.5 else Defs.O_FLOWERS2]
	if r < 0.06:
		return [g, Defs.O_TUFT]
	if r < 0.072:
		return [g, Defs.O_BUSH]
	if r < 0.077:
		return [g, Defs.O_ROCK]
	if r < 0.0785 and nf < -0.25 and k > 0.15:
		return [g, Defs.O_ANTHILL]
	return [g, 0]


static func _beach(shore: float, r: float, r2: float, nd: float) -> Array:
	if shore < 1.2:
		return [Defs.G_SHALLOW, Defs.O_SHELL if r < 0.02 else 0]
	var o := 0
	if shore > 2.5 and r < 0.03:
		o = Defs.O_PALM
	elif r < 0.045:
		o = Defs.O_SHELL
	elif r < 0.053:
		o = Defs.O_DRIFTWOOD
	elif r < 0.059:
		o = Defs.O_ROCK
	elif r < 0.063 and shore > 4.0:
		o = Defs.O_BUSH
	elif r < 0.07 and shore > 5.0:
		o = Defs.O_TUFT
	return [Defs.G_SAND, o]


static func _jungle(r: float, r2: float, nd: float, nl: float, nf: float, k: float, shore: float) -> Array:
	if shore < 2.0:
		return [Defs.G_SAND, Defs.O_PALM if r < 0.04 else 0]
	if nl > 0.68:
		return [Defs.G_WATER, 0]
	if nl > 0.58:
		return [Defs.G_SHALLOW if r2 < 0.6 else Defs.G_MUD, Defs.O_FERN if r < 0.08 else 0]  # swamp
	var g := Defs.G_MUD if nd > 0.45 else Defs.G_JUNGLE_GRASS
	var tree_p := 0.07 + maxf(0.0, nf) * 0.45
	var o := 0
	if r < tree_p:
		o = Defs.O_JUNGLE_TREE if r2 < 0.8 else Defs.O_PALM
	elif r < tree_p + 0.025:
		o = Defs.O_VINE_BUSH
	elif r < tree_p + 0.035:
		o = Defs.O_MUSHROOM
	elif r < tree_p + 0.04:
		o = Defs.O_ROCK
	elif r < tree_p + 0.043 + 0.003 * k:
		o = Defs.O_GOLD_ROCK if k > 0.5 else Defs.O_IRON_ROCK
	elif r < tree_p + 0.14:
		o = Defs.O_FERN
	return [g, o]


static func _colony(r: float, r2: float, nd: float, nl: float, nf: float, k: float, shore: float, nz: float) -> Array:
	## Ruined Colony, in districts (so it's never one flat scrapyard):
	##   overgrown (nf high)    grass taking the ruins back: mutant trees (wood), planters (bio gel), dead trees
	##   industrial (nz high)   plating yards: cargo containers (synth fiber), pallets (wood), loader mechs
	##                          (servo motors), old generators (power cells)
	##   ruins (the rest)       concrete, terminals, scrap, wrecks, lamps, ore
	if shore < 3.0:
		return [Defs.G_GREY_SAND, Defs.O_DEBRIS if r < 0.03 else 0]
	if nl > 0.66:
		return [Defs.G_TOXIC_POOL, 0]
	var o := 0
	if nf > 0.18:   # overgrown
		var g := Defs.G_GRASS if nd > -0.1 else Defs.G_RUST_DIRT
		if r < 0.06:
			o = Defs.O_MUTANT_TREE
		elif r < 0.075:
			o = Defs.O_DEAD_TREE
		elif r < 0.085:
			o = Defs.O_PLANTER
		elif r < 0.092:
			o = Defs.O_CONCRETE
		elif r < 0.096 + 0.003 * k:
			o = Defs.O_IRON_ROCK if r2 < 0.5 else Defs.O_COPPER_ROCK
		elif r < 0.13:
			o = Defs.O_DEBRIS
		return [g, o]
	if nz > 0.22:   # industrial yard
		var g2 := Defs.G_PLATING if nd > -0.25 else Defs.G_RUST_DIRT
		if r < 0.012:
			o = Defs.O_CARGO
		elif r < 0.024:
			o = Defs.O_PALLETS
		elif r < 0.031:
			o = Defs.O_BROKEN_MECH
		elif r < 0.036:
			o = Defs.O_GENERATOR
		elif r < 0.046:
			o = Defs.O_SCRAP_PILE
		elif r < 0.049:
			o = Defs.O_LAMP_POST
		elif r < 0.052:
			o = Defs.O_WRECK
		elif r < 0.08:
			o = Defs.O_DEBRIS
		return [g2, o]
	var g3 := Defs.G_PLATING if nd > 0.32 else Defs.G_RUST_DIRT
	if r < 0.009:
		o = Defs.O_SCRAP_PILE
	elif r < 0.019:
		o = Defs.O_CONCRETE
	elif r < 0.024:
		o = Defs.O_TERMINAL
	elif r < 0.028:
		o = Defs.O_WRECK if r2 < 0.5 else Defs.O_LAMP_POST
	elif r < 0.032 + 0.003 * k:
		o = Defs.O_IRON_ROCK if r2 < 0.6 else Defs.O_COPPER_ROCK
	elif r < 0.037:
		o = Defs.O_DEAD_TREE
	elif r < 0.040:
		o = Defs.O_PALLETS
	elif r < 0.042:
		o = Defs.O_PLANTER
	elif r < 0.044:
		o = Defs.O_GENERATOR
	elif r < 0.07:
		o = Defs.O_DEBRIS
	return [g3, o]


static func _xeno(r: float, r2: float, nd: float, nl: float, nf: float, k: float, shore: float, nz: float) -> Array:
	## Xeno Wilds: purple moss, glowing growth, glowcaps, spine trees, crystals, pod plants;
	## giant carcasses (chitin, hide) in the open and psi blooms where the growth glows.
	if shore < 2.0:
		return [Defs.G_GREY_SAND, 0]
	if nl > 0.64:
		return [Defs.G_XENO_POOL, 0]
	var g := Defs.G_XENO_GLOW if nd > 0.42 or nl > 0.54 else Defs.G_XENO_MOSS
	var tree_p := 0.04 + maxf(0.0, nf) * 0.38
	var o := 0
	if r < tree_p:
		o = Defs.O_GLOWCAP if r2 < 0.55 else Defs.O_SPINE_TREE
	elif r < tree_p + 0.02:
		o = Defs.O_POD_PLANT
	elif r < tree_p + 0.03 + 0.006 * k:
		o = Defs.O_XENO_CRYSTAL
	elif r < tree_p + 0.036:
		o = Defs.O_ROCK
	elif r < tree_p + 0.038 + 0.003 * k:
		o = Defs.O_IRON_ROCK
	elif r < tree_p + 0.041 + (0.004 if nf < 0.0 else 0.0):
		o = Defs.O_CARCASS
	elif r < tree_p + 0.045 + (0.006 if g == Defs.G_XENO_GLOW else 0.0) + 0.002 * k:
		o = Defs.O_PSI_BLOOM
	elif r < tree_p + 0.13:
		o = Defs.O_XENO_TUFT
	return [g, o]


static func _desert(r: float, r2: float, nd: float, nl: float, k: float) -> Array:
	var g := Defs.G_SANDSTONE_FLOOR if nd > 0.6 else Defs.G_DESERT_SAND
	var o := 0
	if r < 0.02:
		o = Defs.O_CACTUS
	elif r < 0.035:
		o = Defs.O_SANDSTONE_ROCK
	elif r < 0.041:
		o = Defs.O_DEAD_TREE
	elif r < 0.049:
		o = Defs.O_BONES
	elif r < 0.052 + 0.003 * k:
		o = Defs.O_GOLD_ROCK
	elif r < 0.062:
		o = Defs.O_PEBBLES
	return [g, o]


static func _snow(r: float, r2: float, nd: float, nl: float, nf: float, k: float) -> Array:
	if nl > 0.58:
		return [Defs.G_ICE, 0]  # frozen lake
	var tree_p := 0.025 + maxf(0.0, nf) * 0.4
	var o := 0
	if r < tree_p:
		o = Defs.O_SNOW_PINE
	elif r < tree_p + 0.012:
		o = Defs.O_ICE_ROCK
	elif r < tree_p + 0.016 + 0.003 * k:
		o = Defs.O_SILVER_ROCK
	elif r < tree_p + 0.022:
		o = Defs.O_ROCK
	elif r < tree_p + 0.026:
		o = Defs.O_DEAD_TREE
	return [Defs.G_SNOW, o]


static func _hills(r: float, r2: float, nd: float, nf: float, k: float, shore: float) -> Array:
	if shore < 1.5:
		return [Defs.G_SAND, 0]
	var g := Defs.G_ROCK_GROUND if nd > 0.35 else Defs.G_DRY_GRASS
	var tree_p := 0.008 + maxf(0.0, nf) * 0.2
	var o := 0
	if r < tree_p:
		o = Defs.O_PINE
	elif r < tree_p + 0.02:
		o = Defs.O_BOULDER
	elif r < tree_p + 0.04:
		o = Defs.O_ROCK
	elif r < tree_p + 0.046 + 0.004 * k:
		o = Defs.O_IRON_ROCK
	elif r < tree_p + 0.051:
		o = Defs.O_COAL_ROCK
	elif r < tree_p + 0.053 + 0.002 * k:
		o = Defs.O_SILVER_ROCK
	elif r < tree_p + 0.055 + 0.002 * k:
		o = Defs.O_GOLD_ROCK
	elif r < tree_p + 0.09:
		o = Defs.O_TUFT
	return [g, o]


static func _volcano(L: WorldLayout, x: int, y: int, r: float, r2: float, nd: float, nl: float, k: float) -> Array:
	var dc := Vector2(x, y).distance_to(Vector2(L.volcano_center))
	if dc < 7.0:
		return [Defs.G_ASH, 0]  # the lair's floor (stamped later)
	if dc < 16.0 + nd * 4.0:
		return [Defs.G_LAVA, 0]  # crater ring
	if absf(L.n_lava.get_noise_2d(x, y)) < 0.03 + 0.02 * k or nl > 0.64:
		return [Defs.G_LAVA, 0]
	var g := Defs.G_ROCK_GROUND if nd > 0.5 else Defs.G_ASH
	var o := 0
	if r < 0.02:
		o = Defs.O_OBSIDIAN_ROCK
	elif r < 0.032:
		o = Defs.O_DEAD_TREE
	elif r < 0.037 + 0.003 * k:
		o = Defs.O_FIRE_CRYSTAL
	elif r < 0.049:
		o = Defs.O_BOULDER
	elif r < 0.055:
		o = Defs.O_BONES
	return [g, o]


# ---------------------------------------------------------------- rivers
static func _river_segments_near(L: WorldLayout, area: Rect2) -> Array:
	var out := []
	for pts in L.rivers:
		var along := 0.0
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg_len := a.distance_to(b)
			var bb := Rect2(a, Vector2.ZERO).expand(b).grow(4.0)
			if bb.intersects(area):
				out.append([a, b, along])
			along += seg_len
	return out


static func _river_at(p: Vector2, segs: Array) -> Array:
	## [distance to the river centre line, distance along the river]
	var best := 1e9
	var along := 0.0
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			along = s[2] + ab.length() * t
	return [best, along]


# ---------------------------------------------------------------- structures + trails
static func _stamp_structures(L: WorldLayout, x0: int, y0: int, g: PackedByteArray, o: PackedByteArray, b: PackedByteArray) -> void:
	var area := Rect2i(x0, y0, CHUNK, CHUNK)
	var key := Vector2i(x0 / CHUNK, y0 / CHUNK)
	# trails first, so structures sit on top of them
	for ti in L.trail_chunks.get(key, []):
		var seg: Array = L.trails[ti]
		var a: Vector2 = seg[0]
		var bb: Vector2 = seg[1]
		var ab := bb - a
		for ly in CHUNK:
			for lx in CHUNK:
				var pt := Vector2(x0 + lx, y0 + ly)
				var t := clampf((pt - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
				var d := pt.distance_to(a + ab * t)
				if d > 1.3:
					continue
				var i := ly * CHUNK + lx
				var gi := g[i]
				if gi == Defs.G_WATER or (gi == Defs.G_SHALLOW and d < 1.2):
					g[i] = Defs.G_BRIDGE
				elif Defs.EDGE_PRIORITY.has(gi) and gi != Defs.G_SHALLOW and (d < 0.6 or rand01(x0 + lx, y0 + ly, L.seed + 31) < 0.35):
					g[i] = Defs.G_DIRT
				if Defs.obj(o[i]).get("block", false) or d < 1.0:
					o[i] = 0
	_clear_circle(L, area, L.spawn_cell, 4, g, o, true)
	for k in L.poi_chunks.get(key, []):
		var poi: Dictionary = L.pois[k]
		var c: Vector2i = poi.cell
		for off in poi.cells:
			var cell: Vector2i = c + off
			if not area.has_point(cell):
				continue
			var i := (cell.y - y0) * CHUNK + (cell.x - x0)
			var v: Array = poi.cells[off]
			if v[0] >= 0:
				var wet := g[i] == Defs.G_WATER or g[i] == Defs.G_SHALLOW
				if v[0] == Defs.G_BRIDGE:
					g[i] = Defs.G_BRIDGE if wet else Defs.G_DIRT  # planks only over the water
				elif not (v[0] == Defs.G_DIRT and wet):
					g[i] = v[0]
			if v[1] >= 0:
				o[i] = v[1]
			elif v[1] == -2 and Defs.obj(o[i]).get("block", false):
				o[i] = 0
			if not Defs.ground(g[i]).walk and v[1] != -1 and not poi.has("bridge") and v[0] < 0:
				g[i] = _fill_ground(L, b[i])
	for c in L.caves:
		var e: Vector2i = c.entrance
		_clear_circle(L, area, e, 2, g, o, false)
		_clear_circle(L, area, e + Vector2i(0, 2), 1, g, o, true)
		if area.has_point(e):
			o[(e.y - y0) * CHUNK + (e.x - x0)] = Defs.O_CAVE_ENTRANCE
	for d in L.dungeons:
		var e: Vector2i = d.entrance
		if not area.grow(6).has_point(e):
			continue
		_clear_circle(L, area, e, 3, g, o, true)
		for c in [e + Vector2i(0, 1), e + Vector2i(0, 2), e + Vector2i(0, 3), e + Vector2i(-1, 1), e + Vector2i(1, 1)]:
			if area.has_point(c):
				g[(c.y - y0) * CHUNK + (c.x - x0)] = Defs.G_STONE_FLOOR
		for pc in [[e, Defs.O_DUNGEON_ENTRANCE], [e + Vector2i(-2, 0), Defs.O_PILLAR], [e + Vector2i(2, 0), Defs.O_PILLAR],
				[e + Vector2i(-2, 2), Defs.O_TORCH], [e + Vector2i(2, 2), Defs.O_TORCH], [e + Vector2i(-3, -1), Defs.O_RUIN_WALL],
				[e + Vector2i(3, -1), Defs.O_RUIN_WALL], [e + Vector2i(-1, 3), Defs.O_SKULL_PILE]]:
			var c: Vector2i = pc[0]
			if area.has_point(c):
				o[(c.y - y0) * CHUNK + (c.x - x0)] = pc[1]


static func _clear_circle(L: WorldLayout, area: Rect2i, center: Vector2i, rad: int, g: PackedByteArray, o: PackedByteArray, fix_ground: bool) -> void:
	for yy in range(-rad, rad + 1):
		for xx in range(-rad, rad + 1):
			if xx * xx + yy * yy > rad * rad + 1:
				continue
			var c := center + Vector2i(xx, yy)
			if area.has_point(c):
				var i := (c.y - area.position.y) * CHUNK + (c.x - area.position.x)
				o[i] = 0
				if fix_ground and not Defs.ground(g[i]).walk:   # the biome's own ground (grass in the forest, rusty dirt in the colony...)
					g[i] = _fill_ground(L, L.biome[L.coarse_index_at(Vector2(c))])


static func _fill_ground(L: WorldLayout, bio: int) -> int:
	## Ground to put under a structure where there was water: the biome's own (grey sand on sci-fi coasts).
	if bio == Defs.B_OCEAN and L.kind == "scifi":
		return Defs.G_GREY_SAND
	return _base_ground(bio)


static func _base_ground(bio: int) -> int:
	match bio:
		Defs.B_BEACH: return Defs.G_SAND
		Defs.B_JUNGLE: return Defs.G_JUNGLE_GRASS
		Defs.B_DESERT: return Defs.G_DESERT_SAND
		Defs.B_SNOW: return Defs.G_SNOW
		Defs.B_HILLS: return Defs.G_DRY_GRASS
		Defs.B_VOLCANO: return Defs.G_ASH
		Defs.B_COLONY: return Defs.G_RUST_DIRT
		Defs.B_XENO: return Defs.G_XENO_MOSS
	return Defs.G_GRASS


# ---------------------------------------------------------------- caves (underground)
static func cave_grid(L: WorldLayout, cave: Dictionary) -> Dictionary:
	## Cellular-automata cave, made once per cave and cached on the layout.
	if cave.has("grid"):
		return cave.grid
	var S := WorldLayout.CAVE_SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = L.seed * 31 + int(cave.id) * 977
	var cells := PackedByteArray()
	cells.resize(S * S)
	for y in S:
		for x in S:
			var edge := x < 2 or y < 2 or x >= S - 2 or y >= S - 2
			cells[y * S + x] = 1 if edge or rng.randf() < 0.47 else 0  # 1 = wall
	for it in 5:
		var nxt := cells.duplicate()
		for y in range(1, S - 1):
			for x in range(1, S - 1):
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if (dx != 0 or dy != 0) and cells[(y + dy) * S + x + dx] == 1:
							n += 1
				nxt[y * S + x] = 1 if n >= 5 else (0 if n <= 3 else cells[y * S + x])
		cells = nxt
	# keep the biggest open area
	var comp := PackedInt32Array()
	comp.resize(S * S)
	comp.fill(-1)
	var best := -1
	var best_size := 0
	var cid := 0
	for i in S * S:
		if cells[i] == 0 and comp[i] < 0:
			var size := 0
			var stack: Array[int] = [i]
			comp[i] = cid
			while not stack.is_empty():
				var j: int = stack.pop_back()
				size += 1
				for d in [-1, 1, -S, S]:
					var q: int = j + d
					if q >= 0 and q < S * S and cells[q] == 0 and comp[q] < 0:
						comp[q] = cid
						stack.append(q)
			if size > best_size:
				best_size = size
				best = cid
			cid += 1
	for i in S * S:
		if cells[i] == 0 and comp[i] != best:
			cells[i] = 1
	# exit ladder: open cell nearest the middle
	var exit := Vector2i(S / 2, S / 2)
	var bd := 1e9
	for y in S:
		for x in S:
			if cells[y * S + x] == 0:
				var d := Vector2(x, y).distance_to(Vector2(S / 2, S / 2))
				if d < bd:
					bd = d
					exit = Vector2i(x, y)
	var objs := PackedByteArray()
	objs.resize(S * S)
	var k := clampf((float(cave.level) - 25.0) / 25.0, 0.0, 1.0)
	for y in S:
		for x in S:
			var i := y * S + x
			if cells[i] == 1 or Vector2(x, y).distance_to(Vector2(exit)) < 3.0:
				continue
			# ores like the cave walls: only next to a wall
			var by_wall := cells[i - 1] == 1 or cells[i + 1] == 1 or cells[i - S] == 1 or cells[i + S] == 1
			var r := rng.randf()
			if by_wall:
				if r < 0.05:
					objs[i] = Defs.O_COAL_ROCK
				elif r < 0.09:
					objs[i] = Defs.O_IRON_ROCK
				elif r < 0.105 + 0.01 * k:
					objs[i] = Defs.O_SILVER_ROCK
				elif r < 0.115 + 0.012 * k:
					objs[i] = Defs.O_GOLD_ROCK
				elif r < 0.12 + 0.01 * k:
					objs[i] = Defs.O_GEM_ROCK
			else:
				if r < 0.012:
					objs[i] = Defs.O_MUSHROOM
				elif r < 0.02:
					objs[i] = Defs.O_BONES
				elif r < 0.024:
					objs[i] = Defs.O_FIRE_CRYSTAL  # glows: a little light in the dark
				elif r < 0.028:
					objs[i] = Defs.O_PEBBLES
	objs[exit.y * S + exit.x] = Defs.O_CAVE_EXIT
	# a treasure chest far from the ladder
	var far := exit
	var fd := 0.0
	for y in S:
		for x in S:
			if cells[y * S + x] == 0 and objs[y * S + x] == 0:
				var d := Vector2(x, y).distance_to(Vector2(exit)) + rng.randf() * 10.0
				if d > fd:
					fd = d
					far = Vector2i(x, y)
	objs[far.y * S + far.x] = Defs.O_CHEST
	cave["grid"] = {"cells": cells, "objs": objs}
	cave["exit"] = cave.origin + exit
	return cave.grid


static func _gen_cave_chunk(L: WorldLayout, x0: int, y0: int, g: PackedByteArray, o: PackedByteArray, b: PackedByteArray) -> void:
	g.fill(Defs.G_CAVE_WALL)
	b.fill(Defs.B_CAVE)
	if x0 + CHUNK > L.dungeon_x0:
		_gen_dungeon_chunk(L, x0, y0, g, o, b)
		return
	var S := WorldLayout.CAVE_SIZE
	for c in L.caves:
		var org: Vector2i = c.origin
		if not Rect2i(org, Vector2i(S, S)).intersects(Rect2i(x0, y0, CHUNK, CHUNK)):
			continue
		var grid := cave_grid(L, c)
		for ly in CHUNK:
			for lx in CHUNK:
				var cx := x0 + lx - org.x
				var cy := y0 + ly - org.y
				if cx < 0 or cy < 0 or cx >= S or cy >= S:
					continue
				var i := ly * CHUNK + lx
				var j := cy * S + cx
				g[i] = Defs.G_CAVE_WALL if grid.cells[j] == 1 else Defs.G_CAVE_FLOOR
				o[i] = grid.objs[j]


static func _gen_dungeon_chunk(L: WorldLayout, x0: int, y0: int, g: PackedByteArray, o: PackedByteArray, b: PackedByteArray) -> void:
	g.fill(Defs.G_DUNGEON_WALL)
	b.fill(Defs.B_DUNGEON)
	for d in L.dungeons:
		var org: Vector2i = d.origin
		var S: int = Dungeons.SIZES[d.size].box
		if not Rect2i(org, Vector2i(S, S)).intersects(Rect2i(x0, y0, CHUNK, CHUNK)):
			continue
		var grid := Dungeons.build(L, d)
		for ly in CHUNK:
			for lx in CHUNK:
				var cx := x0 + lx - org.x
				var cy := y0 + ly - org.y
				if cx < 0 or cy < 0 or cx >= S or cy >= S:
					continue
				var i := ly * CHUNK + lx
				var j := cy * S + cx
				g[i] = grid.g[j]
				o[i] = grid.o[j]
