class_name World
extends Node2D
## The live map. The layout (biomes, POIs, caves) is decided once; chunks of
## 32x32 tiles are generated the first time anything touches them and drawn
## only while the player is near. ALL map edits go through set_object() /
## set_ground() so a future multiplayer layer only has to sync those.

signal map_changed(cell: Vector2i)

const TS := 32
const CHUNK := 32
const VIEW_CHUNKS := 2        # draw chunks within this radius of the player
const ASTAR_SIZE := 128       # local pathfinding window (tiles)
const DIRS8 := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const FULL_SHAPE := [Defs.O_TENT, Defs.O_FENCE, Defs.O_RUIN_WALL, Defs.O_SANDSTONE_WALL, Defs.O_CRATE,
	Defs.O_CHEST, Defs.O_CHEST_OPEN, Defs.O_CAVE_ENTRANCE, Defs.O_WATCHTOWER, Defs.O_WELL, Defs.O_WAGON,
	Defs.O_BEAR_CAVE, Defs.O_LOGPILE, Defs.O_DEN, Defs.O_ALCHEMY_TABLE,
	Defs.O_DUNGEON_ENTRANCE, Defs.O_DCHEST, Defs.O_DCHEST_RICH, Defs.O_BOSS_CHEST, Defs.O_LOCKED_DOOR, Defs.O_CRACKED_WALL,
	Defs.O_ROTTEN_BARRICADE, Defs.O_PIT, Defs.O_PIT_ROPED, Defs.O_ARROW_TRAP, Defs.O_PILLAR, Defs.O_COFFIN, Defs.O_COFFIN_OPEN,
	Defs.O_BOOKSHELF, Defs.O_SHRINE, Defs.O_SHRINE_USED, Defs.O_URN, Defs.O_BRAZIER,
	Defs.O_ARROW_TOWER, Defs.O_BALLISTA, Defs.O_STONE_THROWER, Defs.O_FLAME_BRAZIER, Defs.O_WATCH_BELL, Defs.O_PALISADE,
	Defs.O_FROST_TOWER, Defs.O_VENOM_TOWER, Defs.O_STORM_SPIRE, Defs.O_MENDING_TOTEM,
	Defs.O_SUPPLY_CRATE, Defs.O_SUPPLY_CRATE_OPEN, Defs.O_DRONE_HUB, Defs.O_ESCAPE_POD, Defs.O_DOME_WALL, Defs.O_WRECK, Defs.O_TERMINAL,
	Defs.O_BUNKER_WALL, Defs.O_SANDBAGS, Defs.O_COMMAND_CONSOLE, Defs.O_CONSOLE_OFF, Defs.O_SUPPLY_CRATE_RICH, Defs.O_UFO, Defs.O_UFO_DEAD, Defs.O_UFO_HULL]

var layout: WorldLayout
var width := 0          # overworld size in tiles
var height := 0
var total_width := 0    # overworld + cave strip
var spawn_cell := Vector2i.ZERO

var ground_layer: TileMapLayer
var edge_layers: Array[TileMapLayer] = []
var object_layer: TileMapLayer
var ysort: Node2D
var floor_items: Node2D
var overlay: Overlay

var astar := AStarGrid2D.new()
var pass_doors: Array = []   # closed doors the current path may go through (a bot opens its own doors)
var _astar_rect := Rect2i()
var minimap_image: Image
var minimap_texture: ImageTexture
var _minimap_dirty := false
var _minimap_t := 0.0

var _chunks: Dictionary = {}    # Vector2i -> {"g","o","b"}
var _rendered: Dictionary = {}  # Vector2i -> true
var _drops: Dictionary = {}
var _regrow: Dictionary = {}
var _lights: Dictionary = {}
var lures: Dictionary = {}     # Vector2i -> seconds left
var defenses: Dictionary = {}  # Vector2i -> reload timer (built turrets, see DefenseManager)
var _networking := false
var struct_hp: Dictionary = {}   # damaged buildings: cell -> health left
var edited: Dictionary = {}      # every cell changed since the map was generated (sent to the raider)
var owners: Dictionary = {}      # cell -> team that built it ("player" if missing)
var built: Dictionary = {}       # cell -> [team, object id] for everything a player placed (build limits)


func built_count(team: String, object_id: int) -> int:
	var n := 0
	for c in built:
		if built[c][0] == team and int(built[c][1]) == object_id:
			n += 1
	return n
signal structure_hit(c: Vector2i)


func owner_of(c: Vector2i) -> String:
	return String(owners.get(c, "player"))


func structure_max(c: Vector2i) -> float:
	var od := Defs.obj(get_object(c))
	if od.has("hp"):
		return float(od.hp)
	return 150.0 if od.has("build") else 0.0


func structure_hp(c: Vector2i) -> float:
	return float(struct_hp.get(c, structure_max(c)))


func can_damage_structure(c: Vector2i, team: String) -> bool:
	## The 1v1 core can't be hit: the raider breaks it by right-clicking it (MatchManager.core_break_tick).
	## Nothing breaks during the Raid vs Bot prep.
	if RaidMode.current != null and RaidMode.current.phase != "raid":
		return false
	return structure_max(c) > 0.0 and owner_of(c) != team and not Defs.obj(get_object(c)).get("core", false)


func break_core(c: Vector2i, by: Creature = null) -> void:
	## The raider finished breaking the core.
	var od := Defs.obj(get_object(c))
	struct_hp.erase(c)
	owners.erase(c)
	Effect.burst(cell_pos(c), od.get("color", Color(0.4, 0.9, 1.0)), 40.0)
	Effect.ring(cell_pos(c), Color(0.4, 0.9, 1.0), 90.0, 0.8)
	set_object(c, Defs.O_RUBBLE)
	structure_hit.emit(c)
	if Game.match_mgr:
		Game.match_mgr.on_core_destroyed(by)


func damage_structure(c: Vector2i, dmg: float, attacker: Creature = null, by_team: String = "") -> bool:
	## Buildings have health (in a raid the attacker breaks walls and the core). Returns true if it broke.
	var team := by_team if by_team != "" else (attacker.team if attacker != null else "monster")
	if not can_damage_structure(c, team) or dmg <= 0.0:
		return false
	var od := Defs.obj(get_object(c))
	var left := structure_hp(c) - dmg
	Game.float_text(cell_pos(c) + Vector2(0, -24), str(int(dmg)), Color(1, 0.8, 0.5))
	if left > 0.0:
		struct_hp[c] = left
		structure_hit.emit(c)
		return false
	struct_hp.erase(c)
	owners.erase(c)
	Effect.burst(cell_pos(c), od.get("color", Color(0.7, 0.6, 0.5)), 26.0)
	var was_core: bool = od.get("core", false)
	set_object(c, Defs.O_RUBBLE)
	structure_hit.emit(c)
	if was_core and Game.match_mgr:
		Game.match_mgr.on_core_destroyed(attacker)
	return true


func structures_in(center: Vector2, r: float, team: String) -> Array:
	var out := []
	var c0 := world_to_cell(center)
	var rr := ceili(r / TS)
	for y in range(c0.y - rr, c0.y + rr + 1):
		for x in range(c0.x - rr, c0.x + rr + 1):
			var c := Vector2i(x, y)
			if cell_pos(c).distance_to(center) <= r + 16.0 and can_damage_structure(c, team):
				out.append(c)
	return out


func _trap_cells_near(c: Vector2i, r: int) -> Array:
	var out := []
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var q := Vector2i(x, y)
			if q != c and Defs.obj(get_object(q)).has("trap") and Defs.obj(get_object(q)).has("build"):
				out.append(q)
	return out
var _temp: Dictionary = {}     # Vector2i -> [seconds left, object] (Rampart walls...)
var _regrow_tick := 0.0


var kind := "medieval"   # which world this is (Defs.WORLDS)
var supply_drop: SupplyDrop = null   # the sci-fi world's supply drop event
var epic_hunt: EpicHunt = null       # roaming epic monsters (both worlds)


func generate(seed: int, w: int, h: int, p_kind: String = "") -> void:
	kind = p_kind if p_kind != "" else Game.world_kind
	layout = WorldLayout.new()
	layout.generate(seed, w, h, kind)
	width = w
	height = h
	total_width = layout.total_width
	spawn_cell = layout.spawn_cell
	if kind == "scifi":   # supply drops come down around you now and then
		supply_drop = SupplyDrop.new()
		add_child(supply_drop)
	if kind in ["medieval", "scifi"]:
		epic_hunt = EpicHunt.new()
		add_child(epic_hunt)

	ground_layer = TileMapLayer.new()
	ground_layer.tile_set = _ground_tileset()
	ground_layer.z_index = -10
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/ground.gdshader")
	ground_layer.material = gmat
	add_child(ground_layer)
	var ets := _edge_tileset()
	for k in 8:
		var l := TileMapLayer.new()
		l.tile_set = ets
		l.material = gmat
		l.z_index = -9
		l.collision_enabled = false
		add_child(l)
		edge_layers.append(l)
	floor_items = Node2D.new()
	floor_items.z_index = -5
	add_child(floor_items)
	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	add_child(ysort)
	object_layer = TileMapLayer.new()
	object_layer.tile_set = _object_tileset()
	object_layer.y_sort_enabled = true
	ysort.add_child(object_layer)
	overlay = Overlay.new()
	overlay.z_index = 30
	add_child(overlay)
	var bars := StructBars.new()
	bars.z_index = 31
	add_child(bars)

	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE

	minimap_image = Image.create(total_width, height, false, Image.FORMAT_RGB8)
	minimap_image.fill(Color(0.04, 0.04, 0.05))
	minimap_texture = ImageTexture.create_from_image(minimap_image)
	Game.entities = ysort
	stream_around(cell_pos(spawn_cell), true)


# ---------------------------------------------------------------- tilesets
func _ground_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TS, TS)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/ground.png")
	src.texture_region_size = Vector2i(TS, TS)
	ts.add_source(src, 0)
	var full := PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	for row in Defs.GROUND_COUNT:
		for v in 4:
			src.create_tile(Vector2i(v, row))
			if not Defs.ground(row + 1).walk:
				var td := src.get_tile_data(Vector2i(v, row), 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full)
	return ts


func _edge_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TS, TS)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/ground_edges.png")
	src.texture_region_size = Vector2i(TS, TS)
	ts.add_source(src, 0)
	for row in Defs.GROUND_COUNT:
		for k in 12:   # N S E W, inner corners NE NW SE SW, rounded outer corners NE NW SE SW
			src.create_tile(Vector2i(k, row))
	return ts


const EDGE_DIRS := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0),
	Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1)]


func _draw_edges(c: Vector2i) -> void:
	## Soft, wobbly borders: a higher-priority neighbour spills its texture over this tile's edge.
	var own := get_ground(c)
	var pr: int = Defs.EDGE_PRIORITY.get(own, -1)
	for k in 8:
		var layer := edge_layers[k]
		if pr < 0:
			layer.erase_cell(c)
			continue
		var d: Vector2i = EDGE_DIRS[k]
		var ng := get_ground(c + d)
		var npr: int = Defs.EDGE_PRIORITY.get(ng, -1)
		var show := npr > pr or (npr == pr and ng > own)   # equal rank (sand / desert sand): the higher id spills
		var col := k
		if k >= 4:
			var sx := get_ground(c + Vector2i(d.x, 0))
			var sy := get_ground(c + Vector2i(0, d.y))
			var spr: int = Defs.EDGE_PRIORITY.get(sx, -1)
			if sx == sy and (spr > pr or (spr == pr and sx > own)):
				show = true      # both sides the same higher ground: round this tile's corner off
				col = k + 4
				ng = sx
			elif show:       # inner corner only where both sides are something else
				show = sx != ng and sy != ng
		if show:
			layer.set_cell(c, 0, Vector2i(col, ng - 1))
		else:
			layer.erase_cell(c)


func _object_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TS, TS)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/objects.png")
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	var full := PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	var round := PackedVector2Array()
	for k in 8:
		var a := k * TAU / 8.0 + TAU / 16.0
		round.append(Vector2(cos(a), sin(a)) * 12.0 + Vector2(0, 4))
	for i in Defs.OBJECT_COUNT:
		src.create_tile(Vector2i(i, 0))
		var td := src.get_tile_data(Vector2i(i, 0), 0)
		td.texture_origin = Vector2i(0, 16)
		td.y_sort_origin = 15
		var d := Defs.obj(i + 1)
		if d.get("block", false):
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, full if d.has("build") or (i + 1) in FULL_SHAPE else round)
	return ts


# ---------------------------------------------------------------- chunks
func _chunk_of(c: Vector2i) -> Vector2i:
	return Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)))


func _data(ch: Vector2i) -> Dictionary:
	var d = _chunks.get(ch)
	if d == null:
		d = ChunkGen.generate(layout, ch.x, ch.y)
		_chunks[ch] = d
		_paint_minimap_chunk(ch, d)
	return d


func stream_around(pos: Vector2, immediate: bool = false) -> void:
	var center := _chunk_of(world_to_cell(pos))
	var todo: Array[Vector2i] = []
	for dy in range(-VIEW_CHUNKS, VIEW_CHUNKS + 1):
		for dx in range(-VIEW_CHUNKS, VIEW_CHUNKS + 1):
			var ch := center + Vector2i(dx, dy)
			if not _rendered.has(ch) and ch.x >= 0 and ch.y >= 0 and ch.x * CHUNK < total_width and ch.y * CHUNK < height:
				todo.append(ch)
	todo.sort_custom(func(a, b): return (a - center).length_squared() < (b - center).length_squared())
	var budget := todo.size() if immediate else 2
	for k in mini(budget, todo.size()):
		_render_chunk(todo[k])
	for ch in _rendered.keys():
		if absi(ch.x - center.x) > VIEW_CHUNKS + 2 or absi(ch.y - center.y) > VIEW_CHUNKS + 2:
			_unrender_chunk(ch)


func _render_chunk(ch: Vector2i) -> void:
	var d := _data(ch)
	var x0 := ch.x * CHUNK
	var y0 := ch.y * CHUNK
	for ly in CHUNK:
		for lx in CHUNK:
			var c := Vector2i(x0 + lx, y0 + ly)
			var i := ly * CHUNK + lx
			_draw_ground(c, d.g[i])
			_draw_edges(c)
			_draw_object(c, d.o[i])
			if Defs.obj(d.o[i]).get("light", 0.0) > 0.0:
				_update_light(c)
	_rendered[ch] = true


func _unrender_chunk(ch: Vector2i) -> void:
	var x0 := ch.x * CHUNK
	var y0 := ch.y * CHUNK
	for ly in CHUNK:
		for lx in CHUNK:
			var c := Vector2i(x0 + lx, y0 + ly)
			ground_layer.erase_cell(c)
			object_layer.erase_cell(c)
			for l in edge_layers:
				l.erase_cell(c)
			if _lights.has(c):
				_lights[c].queue_free()
				_lights.erase(c)
	_rendered.erase(ch)


func _draw_ground(c: Vector2i, g: int) -> void:
	var v := (c.x * 7 + c.y * 13 + (c.x * c.y) % 5) % 4
	ground_layer.set_cell(c, 0, Vector2i(v, g - 1))


func _draw_object(c: Vector2i, o: int) -> void:
	if o == 0:
		object_layer.erase_cell(c)
	else:
		object_layer.set_cell(c, 0, Vector2i(o - 1, 0))


func _paint_minimap_chunk(ch: Vector2i, d: Dictionary) -> void:
	for ly in CHUNK:
		for lx in CHUNK:
			var c := Vector2i(ch.x * CHUNK + lx, ch.y * CHUNK + ly)
			if c.x < total_width and c.y < height:
				minimap_image.set_pixelv(c, _minimap_color(d.g[ly * CHUNK + lx], d.o[ly * CHUNK + lx]))
	_minimap_dirty = true


func _minimap_color(g: int, o: int) -> Color:
	var od := Defs.obj(o)
	if od.has("color"):
		return od.color
	return Defs.ground(g).get("color", Color.BLACK)


# ---------------------------------------------------------------- coordinates
func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * TS + TS * 0.5, c.y * TS + TS * 0.5)


func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TS), floori(p.y / TS))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < total_width and c.y < height


static func dist(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func is_cave(c: Vector2i) -> bool:
	return c.x >= width


func is_dungeon(c: Vector2i) -> bool:
	return c.x >= layout.dungeon_x0 - 8 and not layout.dungeon_at(c).is_empty()


# ---------------------------------------------------------------- queries
func _local(c: Vector2i) -> int:
	return (c.y - floori(c.y / float(CHUNK)) * CHUNK) * CHUNK + (c.x - floori(c.x / float(CHUNK)) * CHUNK)


func get_ground(c: Vector2i) -> int:
	if not in_bounds(c):
		return Defs.G_WATER
	return _data(_chunk_of(c)).g[_local(c)]


func get_object(c: Vector2i) -> int:
	if not in_bounds(c):
		return 0
	return _data(_chunk_of(c)).o[_local(c)]


func get_biome(c: Vector2i) -> int:
	if not in_bounds(c):
		return Defs.B_OCEAN
	return _data(_chunk_of(c)).b[_local(c)]


func level_at(c: Vector2i) -> int:
	return layout.level_at(c)


func is_walkable_static(c: Vector2i) -> bool:
	if not in_bounds(c):
		return false
	var d := _data(_chunk_of(c))
	var i := _local(c)
	return Defs.ground(d.g[i]).walk and not Defs.obj(d.o[i]).get("block", false)


func is_walkable(c: Vector2i) -> bool:
	return is_walkable_static(c)


func is_blocked_point(p: Vector2) -> bool:
	return not is_walkable_static(world_to_cell(p))


func creature_at_point(p: Vector2, slack: float = 6.0, exclude: Node = null) -> Creature:
	var best: Creature = null
	var bd := 1e9
	for cr in get_tree().get_nodes_in_group("creatures"):
		if cr.dead or cr.disguised or cr == exclude:
			continue
		var d := minf(p.distance_to(cr.global_position), p.distance_to(cr.global_position + Vector2(0, -12)))
		if d < cr.radius + slack and d < bd:
			bd = d
			best = cr
	return best


func creatures_overlapping(r: Rect2) -> bool:
	for cr in get_tree().get_nodes_in_group("creatures"):
		if not cr.dead and r.grow(cr.radius).has_point(cr.global_position):
			return true
	return false


func station_near(c: Vector2i, station: String, radius: int = 3) -> bool:
	for y in range(c.y - radius, c.y + radius + 1):
		for x in range(c.x - radius, c.x + radius + 1):
			if Defs.obj(get_object(Vector2i(x, y))).get("station", "") == station:
				return true
	return false


# ---------------------------------------------------------------- pathfinding
func _ensure_astar(a: Vector2i, b: Vector2i) -> void:
	var inner := _astar_rect.grow(-4)
	if _astar_rect.size != Vector2i.ZERO and inner.has_point(a) and inner.has_point(b):
		return
	var mid := (a + b) / 2
	_astar_rect = Rect2i(mid - Vector2i(ASTAR_SIZE / 2, ASTAR_SIZE / 2), Vector2i(ASTAR_SIZE, ASTAR_SIZE))
	astar.region = _astar_rect
	astar.update()
	for y in range(_astar_rect.position.y, _astar_rect.end.y):
		for x in range(_astar_rect.position.x, _astar_rect.end.x):
			var c := Vector2i(x, y)
			if not is_walkable_static(c):
				astar.set_point_solid(c, true)


func find_path(from: Vector2i, to: Vector2i, adjacent_ok: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not in_bounds(to) or dist(from, to) > ASTAR_SIZE / 2 - 6:
		return result
	if adjacent_ok and dist(from, to) <= 1:
		return result
	_ensure_astar(from, to)
	var goals: Array[Vector2i] = []
	if adjacent_ok or astar.is_point_solid(to):
		for d in DIRS8:
			var n: Vector2i = to + d
			if _astar_rect.has_point(n) and not astar.is_point_solid(n):
				goals.append(n)
		goals.sort_custom(func(p, q): return dist(from, p) < dist(from, q))
		if not adjacent_ok:
			goals = goals.slice(0, 1)
	else:
		goals.append(to)
	var opened: Array[Vector2i] = []
	for dc in pass_doors:
		if _astar_rect.has_point(dc) and astar.is_point_solid(dc) and Defs.obj(get_object(dc)).has("use"):
			astar.set_point_solid(dc, false)
			opened.append(dc)
	var was_solid := astar.is_point_solid(from)
	astar.set_point_solid(from, false)
	for g in goals:
		var p := astar.get_id_path(from, g)
		if p.size() > 1 and (result.is_empty() or p.size() - 1 < result.size()):
			result.clear()
			for k in range(1, p.size()):
				result.append(p[k])
	astar.set_point_solid(from, was_solid)
	for dc in opened:
		astar.set_point_solid(dc, true)
	return result


func line_clear(a: Vector2, b: Vector2, r: float = 9.0) -> bool:
	var len := a.distance_to(b)
	var steps := maxi(1, int(len / 6.0))
	var n := (b - a).normalized().orthogonal() * r
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		if is_blocked_point(p) or is_blocked_point(p + n) or is_blocked_point(p - n):
			return false
	return true


func find_path_points(from: Vector2, to: Vector2, r: float = 9.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if line_clear(from, to, r):
		out.append(to)
		return out
	var fc := world_to_cell(from)
	var tc := world_to_cell(to)
	var goal_exact := is_walkable_static(tc)
	var cells := find_path(fc, tc, not goal_exact)
	if cells.is_empty():
		return out
	var pts: Array[Vector2] = []
	for c in cells:
		pts.append(cell_pos(c))
	if goal_exact:
		pts[pts.size() - 1] = to
	var cur := from
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not line_clear(cur, pts[j], r):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


# ---------------------------------------------------------------- edits
func set_object(c: Vector2i, id: int) -> void:
	if not in_bounds(c):
		return
	if Defs.obj(id).has("lure"):
		lures[c] = Defs.LURE_TIME
	elif lures.has(c):
		lures.erase(c)
	if struct_hp.has(c) and id != get_object(c):
		struct_hp.erase(c)
	if built.has(c) and id != int(built[c][1]):
		built.erase(c)   # destroyed / dismantled: frees a slot under the build limit
	if Defs.obj(id).has("defense"):
		defenses[c] = 0.5
	elif defenses.has(c):
		defenses.erase(c)
	var ch := _chunk_of(c)
	_data(ch).o[_local(c)] = id
	if _rendered.has(ch):
		_draw_object(c, id)
		_update_light(c)
	if _astar_rect.has_point(c):
		astar.set_point_solid(c, not is_walkable_static(c))
	minimap_image.set_pixelv(c, _minimap_color(get_ground(c), id))
	_minimap_dirty = true
	map_changed.emit(c)
	edited[c] = true
	if Game.net:
		Game.net.send_edit(c, get_ground(c), id)


func set_ground(c: Vector2i, id: int) -> void:
	if not in_bounds(c):
		return
	var ch := _chunk_of(c)
	_data(ch).g[_local(c)] = id
	if _rendered.has(ch):
		_draw_ground(c, id)
		_draw_edges(c)
		for d in EDGE_DIRS:
			if _rendered.has(_chunk_of(c + d)):
				_draw_edges(c + d)
	if _astar_rect.has_point(c):
		astar.set_point_solid(c, not is_walkable_static(c))
	minimap_image.set_pixelv(c, _minimap_color(id, get_object(c)))
	_minimap_dirty = true
	map_changed.emit(c)
	edited[c] = true
	if Game.net:
		Game.net.send_edit(c, id, get_object(c))


func harvest(c: Vector2i) -> Array:
	var id := get_object(c)
	var h: Dictionary = Defs.obj(id).get("harvest", {})
	if h.is_empty():
		return []
	var got := []
	for d in h.drops:
		var n := randi_range(int(d[1]), int(d[2]))
		if n > 0:
			got.append([d[0], n])
	if h.get("loot", false):   # nests / consoles: loot of the world you're in
		got.append_array(_roll_scifi_loot(level_at(c), true) if kind == "scifi" else _roll_loot(level_at(c)))
	set_object(c, int(h.get("becomes", 0)))
	if Defs.obj(id).get("unseals", false):
		unseal_near(c)
	if Defs.obj(id).get("flood", false):
		var todo: Array[Vector2i] = [c]
		while not todo.is_empty():
			var q: Vector2i = todo.pop_back()
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if get_object(q + dd) == id:
					set_object(q + dd, int(h.get("becomes", 0)))
					todo.append(q + dd)
	if h.has("regrow"):
		_regrow[c] = [float(h.regrow), id]
	return got


const LOOT := {
	1: [["wood", 4, 10], ["copper_ore", 3, 6], ["berries", 3, 6], ["lesser_heal_potion", 1, 2], ["copper_ore", 2, 6], ["stone", 4, 8]],
	2: [["iron_ore", 4, 8], ["silver_ore", 2, 4], ["gold_ore", 1, 3], ["coal", 3, 6], ["gem", 0, 1], ["lesser_heal_potion", 2, 3], ["hardwood", 3, 6]],
	3: [["iron_ore", 8, 16], ["gold_ore", 2, 5], ["gem", 1, 2], ["lesser_heal_potion", 3, 5], ["silver_ore", 3, 6]],
	4: [["obsidian", 2, 5], ["fire_crystal", 1, 3], ["gem", 2, 4], ["lesser_heal_potion", 4, 6], ["gold_ore", 3, 6]],
}


func unseal_near(c: Vector2i, r: int = 18) -> int:
	## A base's core was taken (console hacked, hive heart killed) or a lair's champion fell: its sealed
	## armories / locked hoards open.
	var n := 0
	var hoards := 0
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var a := Vector2i(x, y)
			if get_object(a) == Defs.O_ARMORY_SEALED:
				set_object(a, Defs.O_ARMORY)
				Effect.burst(cell_pos(a), Color(0.3, 1.0, 0.5), 30.0)
				n += 1
			elif get_object(a) == Defs.O_TREASURE_SEALED:
				set_object(a, Defs.O_LAIR_CHEST)
				Effect.burst(cell_pos(a), Color(1.0, 0.85, 0.3), 30.0)
				hoards += 1
	if hoards > 0:
		Game.message("The chains fall away: the champion's hoard is open! Right click to loot.", Color(1, 0.85, 0.35))
	if n > 0:
		Game.message("The seals release: %d armory %s open! Right click to loot." % [n, "locker is" if n == 1 else "lockers are"], Color(0.4, 1, 0.6))
	return n


# Sci-fi supply crates: [item, min, max] by tier: 1 colony (below 12), 2 colony edge / outer xeno, 3 deep xeno (22+)
const SCIFI_LOOT := {
	1: [["scrap_metal", 3, 7], ["circuit_board", 1, 3], ["synth_fiber", 1, 3], ["stim_pack", 1, 2], ["power_cell", 0, 1], ["servo_motor", 0, 1],
		["plasma_grenade", 0, 2], ["coins", 5, 20]],
	2: [["power_cell", 1, 3], ["servo_motor", 1, 2], ["chitin_plate", 1, 3], ["xeno_crystal", 1, 2], ["psi_membrane", 0, 1], ["nano_medkit", 1, 1],
		["spore_bomb", 0, 2], ["acid_gland", 0, 2], ["coins", 10, 35]],
	3: [["xeno_crystal", 2, 4], ["chitin_plate", 2, 4], ["psi_membrane", 1, 2], ["xeno_hide", 1, 3], ["acid_gland", 1, 3], ["alien_alloy", 0, 2],
		["power_cell", 1, 3], ["nano_medkit", 1, 2], ["coins", 20, 50]],
}
# a lucky crate also holds a piece of gear
const SCIFI_GEAR := {1: ["scrap_talons", "scrap_glaive", "scrap_blaster", "circuit_focus", "fiber_whip", "scrap_plate", "scavenger_rig", "mag_boots", "circuit_ring",
		"scrap_katana", "scrap_knuckles", "scrap_rifle", "scrap_smg", "scrap_launcher", "scrap_projector", "repair_kit", "emp_grenade",
		"scrap_carbine", "scrap_shotgun", "scrap_minigun", "scrap_flamer", "scrap_drone", "scrap_walker", "scrap_copter", "scrap_riot_shield", "frag_grenade", "field_medkit", "relay_carbine"],
	2: ["servo_claws", "arc_glaive", "pulse_rifle", "charged_focus", "shock_lash", "synth_shell", "synth_plating", "psi_ring", "xeno_striders",
		"servo_saber", "hydraulic_fist", "rail_carbine", "pulse_smg", "rocket_pod", "shield_emitter", "stealth_suit", "thruster_boots", "overclock_chip",
		"legion_carbine", "combat_shotgun", "assault_minigun", "napalm_projector", "assault_drone", "combat_mech_bot", "strike_gunship", "legion_shield", "trooper_armor", "combat_stim", "salvaged_railgun"],
	3: ["chitin_rippers", "crystal_glaive", "acid_blaster", "psi_crystal", "acid_tendril", "chitin_carapace", "chitin_suit", "crystal_edge",
		"chitin_crusher", "xeno_railgun", "acid_smg", "hive_launcher", "crystal_aegis", "combat_chassis", "heavy_blaster", "acid_scattergun",
		"plasma_gatling", "spore_torch", "chitin_bulwark", "hive_drone_rig", "chitin_golem", "xeno_bomber", "engineer_rig", "medal_of_valor", "targeting_chip"]}


# Gear you can't craft: each kind of place has its own (items.json "exclusive")
const EXCLUSIVE_CHANCE := {"outpost": 0.6, "station": 0.6, "citadel": 0.75, "supply": 0.4, "elite": 0.1}
const BASE_SOURCE := {"military_base": "outpost", "research_station": "station", "hive_citadel": "citadel"}
static var _exclusive := {}


static func exclusives(source: String) -> Array:
	if _exclusive.is_empty():
		for id in Items.defs:
			var src := String(Items.defs[id].get("exclusive", ""))
			if src != "":
				if not _exclusive.has(src):
					_exclusive[src] = []
				_exclusive[src].append(id)
	return _exclusive.get(source, [])


func roll_exclusive(source: String, force: bool = false) -> String:
	## Maybe one of this place's exclusive items ("" = not this time). Prefers what your class can use.
	if not force and randf() >= float(EXCLUSIVE_CHANCE.get(source, 0.0)):
		return ""
	var all := exclusives(source)
	if all.is_empty():
		return ""
	var p := Game.player
	var mine := all.filter(func(id): return p == null or Items.class_owner(String(id)) in ["", p.char_class])
	var pool: Array = mine if not mine.is_empty() else all
	return String(pool[randi() % pool.size()])


func base_source_at(c: Vector2i) -> String:
	## Which big base this cell belongs to ("outpost" / "station" / "citadel", "" = none).
	var best := ""
	var bd := 20.0
	for q in layout.pois:
		if BASE_SOURCE.has(q.type):
			var d := Vector2(q.cell).distance_to(Vector2(c))
			if d < bd:
				bd = d
				best = BASE_SOURCE[q.type]
	return best


static func scifi_tier(lvl: int) -> int:
	return 1 if lvl < 12 else (2 if lvl < 22 else 3)


static func is_equipment(id: String) -> bool:
	var d := Items.get_def(id)
	for k in ["weapon", "armor", "boots", "ring", "amulet", "shield", "charm"]:
		if d.has(k):
			return true
	return false


func scifi_gear(tier: int, equip_only: bool = false) -> String:
	## A random piece from the tier's list (equip_only: weapons / armor / trinkets, no grenades or kits).
	var g: Array = SCIFI_GEAR[clampi(tier, 1, 3)]
	if equip_only:
		g = g.filter(func(id): return is_equipment(id))
	return g[randi() % g.size()]


func roll_scifi_drop(lvl: int) -> Array:
	## An elite's drop in the sci-fi world: a couple of parts and often a piece of gear.
	var table: Array = SCIFI_LOOT[scifi_tier(lvl)].duplicate()
	table.shuffle()
	var got := []
	for e in table.slice(0, 2):
		var n := randi_range(maxi(1, int(e[1])), int(e[2]))
		got.append([e[0], n])
	if randf() < 0.4:
		got.append([scifi_gear(scifi_tier(lvl)), 1])
	var ex := roll_exclusive("elite")
	if ex != "":
		got.append([ex, 1])
	return got


func _roll_armory(lvl: int) -> Array:
	## An unsealed armory: two pieces of gear a tier ABOVE the zone (top tier deep in the wilds),
	## plus a rich crate's worth of parts.
	var tier := mini(3, scifi_tier(lvl) + 1)
	var got := _roll_scifi_loot(lvl, true).filter(func(e): return not is_equipment(String(e[0])))
	var a := scifi_gear(tier, true)
	var b := scifi_gear(tier, true)
	for i in 6:
		if b != a:
			break
		b = scifi_gear(tier, true)
	got.append([a, 1])
	got.append([b, 1])
	return got


func _roll_scifi_loot(lvl: int, rich: bool = false) -> Array:
	## rich (military crates, consoles): more rolls, doubled amounts and always a piece of gear
	var tier := scifi_tier(lvl)
	var table: Array = SCIFI_LOOT[tier].duplicate()
	table.shuffle()
	var got := []
	for e in table.slice(0, 6 if rich else 4):
		var n := randi_range(int(e[1]), int(e[2])) * (2 if rich else 1)
		if n > 0:
			got.append([e[0], n])
	if rich or randf() < 0.25:
		got.append([scifi_gear(tier), 1])
	return got


func open_chest(c: Vector2i) -> Array:
	var od := Defs.obj(get_object(c))
	if not od.get("chest", false):
		return []
	if od.get("armory", false):
		var got_a := _roll_armory(level_at(c))
		var ex_a := roll_exclusive(base_source_at(c))
		if ex_a != "":
			got_a.append([ex_a, 1])
			Game.message("Inside: %s! (only found here)" % Items.name_of(ex_a), Color(1, 0.8, 0.3))
		set_object(c, Defs.O_ARMORY_OPEN)
		return got_a
	if od.get("scrate", false):
		var got_s := _roll_scifi_loot(level_at(c), od.get("rich", false))
		if supply_drop != null and supply_drop.phase == "down" and supply_drop.cell == c:
			var ex_s := roll_exclusive("supply")
			if ex_s != "":
				got_s.append([ex_s, 1])
				Game.message("The supply drop held %s! (only found in supply drops)" % Items.name_of(ex_s), Color(1, 0.8, 0.3))
		set_object(c, Defs.O_SUPPLY_CRATE_OPEN)
		return got_s
	if od.get("lair", false):
		var got_l := _roll_lair(level_at(c))
		set_object(c, Defs.O_CHEST_OPEN)
		return got_l
	if od.has("dchest"):
		var got_d := Dungeons.roll_chest(String(od.dchest))
		var dg := layout.dungeon_at(c)
		if not dg.is_empty() and c in dg.get("key_chests", []):
			got_d.append(["dungeon_key", 1])
		set_object(c, Defs.O_CHEST_OPEN)
		return got_d
	var got := _roll_loot(level_at(c))
	set_object(c, Defs.O_CHEST_OPEN)
	return got


# Gear that turns up out in the world (chests, champions, epics): never the dungeon-only pieces.
const WORLD_GEAR := ["serrated_sword", "studded_club", "rangers_shortbow", "poachers_longbow", "siege_crossbow", "pilgrim_staff",
	"glass_wand", "bone_runes", "brigand_knife", "ironbound_shield", "scout_ring", "old_soldiers_mail", "thorn_scepter",
	"sacrificial_dagger", "stone_sling", "hunters_spear"]
const WORLD_GEAR_CHANCE := 0.3     # an ordinary chest out in the world holds a piece of gear this often


func roll_world_gear(lvl: int) -> String:
	if kind == "scifi":
		return scifi_gear(scifi_tier(lvl), true)
	return WORLD_GEAR[randi() % WORLD_GEAR.size()]


func _roll_loot(lvl: int) -> Array:
	var tier := 1 if lvl < 25 else (2 if lvl < 50 else (3 if lvl < 70 else 4))
	var table: Array = LOOT[tier].duplicate()
	table.shuffle()
	var got := []
	var rolls := 3
	for e in table.slice(0, rolls):
		var n := randi_range(int(e[1]), int(e[2]))
		if n > 0:
			got.append([e[0], n])
	if randf() < WORLD_GEAR_CHANCE:
		got.append([roll_world_gear(lvl), 1])
	return got


func _roll_lair(lvl: int) -> Array:
	## A champion's hoard: a rich chest's worth of materials and coins plus two pieces of gear.
	var got := []
	if kind == "scifi":
		got = _roll_scifi_loot(lvl, true).filter(func(e): return not is_equipment(String(e[0])))
	else:
		var tier := 1 if lvl < 25 else (2 if lvl < 50 else (3 if lvl < 70 else 4))
		var table: Array = LOOT[tier].duplicate()
		table.shuffle()
		for e in table.slice(0, 4):
			got.append([e[0], randi_range(maxi(1, int(e[1])), int(e[2])) * 2])
		got.append(["coins", randi_range(40, 90)])
	var a := roll_world_gear(lvl)
	var b := roll_world_gear(lvl)
	for i in 6:
		if b != a:
			break
		b = roll_world_gear(lvl)
	got.append([a, 1])
	got.append([b, 1])
	return got


func can_place(c: Vector2i, item: Dictionary) -> bool:
	if not in_bounds(c) or not Defs.ground(get_ground(c)).walk:
		return false
	var o := get_object(c)
	if item.has("floor"):
		return not Defs.obj(o).get("block", false) and Defs.ground(get_ground(c)).get("build", "") != item.floor
	if o != 0 and not Defs.obj(o).get("deco", false):
		return false
	var oid := Defs.object_id(item.get("place", ""))
	if Defs.obj(oid).get("block", false) and creatures_overlapping(Rect2(Vector2(c * TS), Vector2(TS, TS))):
		return false
	return true


func place(c: Vector2i, item: Dictionary, team: String = "player") -> void:
	if item.has("floor"):
		set_ground(c, Defs.ground_id(item.floor))
	else:
		_regrow.erase(c)
		set_object(c, Defs.object_id(item.place))
		built[c] = [team, get_object(c)]
		if team != "player":
			owners[c] = team
		if Defs.obj(get_object(c)).get("core", false) and Game.match_mgr:
			Game.match_mgr.on_core_placed(c)


func spawn_drop(c: Vector2i, id: String, count: int) -> void:
	for d in _drops.get(c, []):
		if is_instance_valid(d) and d.item_id == id:
			d.count += count
			return
	var drop := ItemDrop.new()
	drop.item_id = id
	drop.count = count
	drop.cell = c
	drop.position = cell_pos(c) + Vector2(randf_range(-4, 4), randf_range(-2, 4))
	floor_items.add_child(drop)
	if not _drops.has(c):
		_drops[c] = []
	_drops[c].append(drop)


func has_drops(c: Vector2i) -> bool:
	return not _drops.get(c, []).filter(func(d): return is_instance_valid(d)).is_empty()


# ---------------------------------------------------------------- traps + lures
func trigger_trap(c: Vector2i, cr: Creature) -> void:
	var od := Defs.obj(get_object(c))
	if not od.has("trap"):   # most steps: nothing here
		_trigger_trap(c, cr)
		return
	var prev := CombatLog.push(String(od.get("name", "trap")).capitalize(), null)   # the arena / raid report
	_trigger_trap(c, cr)
	CombatLog.pop(prev)


func _trigger_trap(c: Vector2i, cr: Creature) -> void:
	var o := get_object(c)
	var d := Defs.obj(o)
	if d.get("web", false):  # natural spider webs catch anyone without good boots
		if not (cr is Player and cr.trap_immune()):
			cr.add_status("slow", 1.2)
		return
	if d.has("dtrap"):   # dungeon traps only bite you
		if cr is Player and Game.dungeons:
			Game.dungeons.spring_trap(c, cr)
		return
	if not d.has("trap"):
		return
	# your own traps don't hit you; in a raid they hit the other player
	if cr.team == owner_of(c) or (cr is Ally and cr.team == owner_of(c)):
		return
	var t: Dictionary = d.trap
	var p := RaidMode.owner_player(owner_of(c))   # whose trap it is (its level and trap bonuses count)
	var tk := 1.0 + (p.order_minor("trap_dmg") if p else 0.0) + (0.4 if p and p.has_milestone("hidden_traps") else 0.0)
	if p and p.has_milestone("rigged"):
		var dmg_r := (12.0 + p.level * 2.0) * tk
		Effect.burst(cell_pos(c), Color(1, 0.6, 0.3), 48.0)
		for e in Skills.in_circle(cell_pos(c), 48.0):
			if e != cr:
				e.take_damage(dmg_r, p)
		cr.take_damage(dmg_r, p)
		if cr.dead:
			return
	if p and p.has_milestone("trap_network") and not _networking:
		_networking = true
		for oc in _trap_cells_near(c, 4):
			for e in Skills.in_circle(cell_pos(oc), 30.0):
				if e != cr:
					trigger_trap(oc, e)
		_networking = false
	if t.has("damage"):
		cr.take_damage((float(t.damage) + (p.level * 2.0 if p else 0.0)) * tk, p)
	if cr.dead:
		return
	if t.has("slow"):
		cr.add_status("slow", float(t.slow))
	if t.has("stun"):
		cr.add_status("stun", float(t.stun))
	if t.has("root"):
		cr.add_status("root", float(t.root))
	if t.has("burn"):   # fire grate: sets you alight while you stand on it
		cr.poison((4.0 + (p.level * 0.6 if p else 0.0)) * tk, float(t.burn))
	if t.has("blast"):  # blast mine: hurts everything around, not just who stepped on it
		var bd := (float(t.damage) + (p.level * 2.0 if p else 0.0)) * tk * 0.6
		Effect.burst(cell_pos(c), Color(1.0, 0.55, 0.2), float(t.blast))
		for e in Skills.in_circle(cell_pos(c), float(t.blast), owner_of(c)):
			if e != cr:
				e.take_damage(bd, p)
	if t.has("slip"):
		var dir := cr.velocity.normalized() if cr.velocity.length() > 5.0 else cr.facing
		cr.force_move(dir * maxf(cr.speed, 90.0) * 1.1, float(t.slip))
		Game.float_text(cr.global_position + Vector2(0, -36), "Slip!", Color(0.5, 1, 0.6))
	Effect.burst(cell_pos(c), Color(0.9, 0.8, 0.6), 12.0)
	if t.get("consume", false):
		if p and p.has_milestone("quick_setup") and randf() < 0.5:
			Game.float_text(cell_pos(c) + Vector2(0, -20), "rearmed", Color(0.8, 0.6, 1))
		else:
			set_object(c, 0)


func place_temp(c: Vector2i, id: int, t: float) -> bool:
	## A temporary object (e.g. Rampart's wall) that vanishes after t seconds.
	if get_object(c) != 0 and not Defs.obj(get_object(c)).get("deco", false):
		return false
	if not Defs.ground(get_ground(c)).walk or creatures_overlapping(Rect2(Vector2(c * TS), Vector2(TS, TS))):
		return false
	set_object(c, id)
	_temp[c] = [t, id]
	Effect.burst(cell_pos(c), Color(0.7, 0.75, 0.8), 16.0)
	return true


func nearest_lure_for(kind: String, pos: Vector2, radius: float) -> Variant:
	var best: Variant = null
	var bd := radius
	for c in lures:
		var lk: Array = Defs.obj(get_object(c)).get("lure", [])
		if kind in lk or "*" in lk:
			var d := pos.distance_to(cell_pos(c))
			if d < bd:
				bd = d
				best = cell_pos(c)
	return best


# ---------------------------------------------------------------- caves
func cave_entry_point(entrance: Vector2i) -> Vector2:
	## Where you appear when you go down this entrance.
	var cave := layout.cave_for_entrance(entrance)
	if cave.is_empty():
		return Vector2.INF
	ChunkGen.cave_grid(layout, cave)
	var ex: Vector2i = cave.exit
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if is_walkable_static(ex + d):
			return cell_pos(ex + d)
	return cell_pos(ex)


func cave_exit_point(cell_in_cave: Vector2i) -> Vector2:
	## Where you come back out above ground.
	var cave := layout.cave_at(cell_in_cave)
	if cave.is_empty():
		return cell_pos(spawn_cell)
	var e: Vector2i = cave.entrance
	return cell_pos(e + Vector2i(0, 2))


# ---------------------------------------------------------------- tick
func _process(delta: float) -> void:
	if Game.player:
		stream_around(Game.player.global_position)
	for c in _temp.keys():
		_temp[c][0] -= delta
		if _temp[c][0] <= 0.0:
			if get_object(c) == _temp[c][1]:
				set_object(c, 0)
				Effect.burst(cell_pos(c), Color(0.7, 0.75, 0.8), 14.0)
			_temp.erase(c)
	for c in lures.keys():
		lures[c] -= delta
		if lures[c] <= 0.0:
			set_object(c, 0)  # eaten / picked over
	_regrow_tick += delta
	if _regrow_tick >= 1.0:
		for c in _regrow.keys():
			_regrow[c][0] -= _regrow_tick
			if _regrow[c][0] <= 0.0:
				if not Defs.obj(_regrow[c][1]).get("block", false) or not creatures_overlapping(Rect2(Vector2(c * TS), Vector2(TS, TS))):
					set_object(c, _regrow[c][1])
					_regrow.erase(c)
		_regrow_tick = 0.0
	_minimap_t -= delta
	if _minimap_dirty and _minimap_t <= 0.0:
		minimap_texture.update(minimap_image)
		_minimap_dirty = false
		_minimap_t = 0.5


func _update_light(c: Vector2i) -> void:
	if _lights.has(c):
		_lights[c].queue_free()
		_lights.erase(c)
	var lt: float = Defs.obj(get_object(c)).get("light", 0.0)
	if lt > 0.0:
		var l := PointLight2D.new()
		l.texture = Game.light_texture()
		l.color = Color(1.0, 0.75, 0.45)
		l.texture_scale = 0.75 * lt
		l.set_meta("base_energy", 0.75)
		l.add_to_group("world_lights")
		l.position = cell_pos(c)
		add_child(l)
		_lights[c] = l
