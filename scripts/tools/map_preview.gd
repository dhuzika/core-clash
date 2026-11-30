class_name MapPreview
## Renders whole maps to PNG so we can judge the generator across many seeds.
##   godot --headless --path . -- --preview-map=out.png --seeds=1,2,3,4,5,6
##   godot --headless --path . -- --preview-full=out.png --seed=42   (every tile, slower)

const PX := 3  # screen pixels per coarse cell in the overview


static func overview(seeds: Array, out_path: String) -> void:
	var cols := mini(3, seeds.size())
	var rows := ceili(seeds.size() / 3.0)
	var tile := Game.WORLD_W / WorldLayout.SCALE * PX
	var sheet := Image.create(cols * (tile + 8) + 8, rows * (tile + 8) + 8, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.08, 0.1))
	for k in seeds.size():
		var t0 := Time.get_ticks_msec()
		var L := WorldLayout.new()
		L.generate(int(seeds[k]), Game.WORLD_W, Game.WORLD_H, Game.world_kind)
		var img := draw_layout(L)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(8 + (k % 3) * (tile + 8), 8 + (k / 3) * (tile + 8)))
		var types := {}
		for q in L.pois:
			types[q.type] = types.get(q.type, 0) + 1
		print("   structures: ", types)
		print("seed %d: layout %d ms, %d regions, %d POIs, %d caves, %d rivers, biomes %s" % [
			int(seeds[k]), Time.get_ticks_msec() - t0, L.regions.size(), L.pois.size(), L.caves.size(), L.rivers.size(), _biome_counts(L)])
	sheet.save_png(out_path)
	print("saved ", out_path)


static func _biome_counts(L: WorldLayout) -> String:
	var c := {}
	for i in L.cw * L.ch:
		if L.land[i] == 1:
			var n: String = Defs.biome(L.biome[i]).name
			c[n] = c.get(n, 0) + 1
	return str(c)


static func draw_layout(L: WorldLayout) -> Image:
	var img := Image.create(L.cw * PX, L.ch * PX, false, Image.FORMAT_RGB8)
	for y in L.ch:
		for x in L.cw:
			var i := L.idx(x, y)
			var col: Color = Defs.biome(L.biome[i]).color
			if L.land[i] == 1:
				# darker = more dangerous inside the tier
				var lr: Vector2 = Defs.TIER_LEVELS[int(Defs.biome(L.biome[i]).tier)]
				var k := (L.level[i] - lr.x) / (lr.y - lr.x)
				col = col.darkened(k * 0.35)
				if L.ridge[i] == 1:
					col = Color(0.3, 0.29, 0.28)
				# tier borders as thin dark lines
				for d in [Vector2i(1, 0), Vector2i(0, 1)]:
					if L.cin(x + d.x, y + d.y):
						var j := L.idx(x + d.x, y + d.y)
						if L.land[j] == 1 and Defs.biome(L.biome[j]).tier != Defs.biome(L.biome[i]).tier:
							col = col.darkened(0.45)
			img.fill_rect(Rect2i(x * PX, y * PX, PX, PX), col)
	var s := float(PX) / WorldLayout.SCALE
	for pts in L.rivers:
		for i in range(pts.size() - 1):
			_line(img, pts[i] * s, pts[i + 1] * s, Color(0.25, 0.5, 0.95))
	for p in L.pois:
		_dot(img, Vector2(p.cell) * s, 3, Color.WHITE, Color.BLACK)
	for c in L.caves:
		_dot(img, Vector2(c.entrance) * s, 3, Color.BLACK, Color.WHITE)
	_dot(img, Vector2(L.volcano_center) * s, 5, Color(1, 0.5, 0.1), Color.BLACK)
	_dot(img, Vector2(L.spawn_cell) * s, 5, Color(1, 0.1, 0.1), Color.WHITE)
	return img


static func _line(img: Image, a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(a.distance_to(b)) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			img.set_pixel(int(p.x), int(p.y), col)


static func _dot(img: Image, p: Vector2, r: int, fill: Color, border: Color) -> void:
	img.fill_rect(Rect2i(int(p.x) - r - 1, int(p.y) - r - 1, r * 2 + 3, r * 2 + 3).intersection(Rect2i(Vector2i.ZERO, img.get_size())), border)
	img.fill_rect(Rect2i(int(p.x) - r, int(p.y) - r, r * 2 + 1, r * 2 + 1).intersection(Rect2i(Vector2i.ZERO, img.get_size())), fill)


static func full(seed: int, out_path: String, step: int = 2) -> void:
	## Every tile (sampled every `step` tiles), coloured like the minimap.
	var t0 := Time.get_ticks_msec()
	var L := WorldLayout.new()
	L.generate(seed, Game.WORLD_W, Game.WORLD_H, Game.world_kind)
	var n := Game.WORLD_W / step
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var CH := ChunkGen.CHUNK
	for cy in Game.WORLD_H / CH:
		for cx in Game.WORLD_W / CH:
			var d := ChunkGen.generate(L, cx, cy)
			for ly in range(0, CH, step):
				for lx in range(0, CH, step):
					var i := ly * CH + lx
					var od := Defs.obj(d.o[i])
					var col: Color = od.color if od.has("color") else Defs.ground(d.g[i]).color
					img.set_pixel((cx * CH + lx) / step, (cy * CH + ly) / step, col)
	img.save_png(out_path)
	print("full map seed %d in %d ms -> %s" % [seed, Time.get_ticks_msec() - t0, out_path])


static func area(seed: int, out_path: String, radius: int = 128) -> void:
	## Every tile around the spawn, 3 px per tile, to judge vegetation / structures / trails.
	var L := WorldLayout.new()
	L.generate(seed, Game.WORLD_W, Game.WORLD_H, Game.world_kind)
	var o := L.spawn_cell - Vector2i(radius, radius)
	var n := radius * 2
	var img := Image.create(n * 3, n * 3, false, Image.FORMAT_RGB8)
	var cache := {}
	for y in n:
		for x in n:
			var c := o + Vector2i(x, y)
			var key := Vector2i(floori(c.x / 32.0), floori(c.y / 32.0))
			if not cache.has(key):
				cache[key] = ChunkGen.generate(L, key.x, key.y)
			var d: Dictionary = cache[key]
			var i := (c.y - key.y * 32) * 32 + (c.x - key.x * 32)
			var col: Color = Defs.ground(d.g[i]).color
			var od := Defs.obj(d.o[i])
			if d.o[i] != 0:
				col = od.color if od.has("color") else col.darkened(0.15)
			img.fill_rect(Rect2i(x * 3, y * 3, 3, 3), col)
	for p in L.pois:
		var rel: Vector2i = (p.cell - o) * 3
		if rel.x > 0 and rel.y > 0 and rel.x < n * 3 and rel.y < n * 3:
			_dot(img, Vector2(rel), 2, Color(1, 1, 1), Color(0, 0, 0))
	img.save_png(out_path)
	print("area saved ", out_path)
