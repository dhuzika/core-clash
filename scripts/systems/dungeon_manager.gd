class_name DungeonManager
extends Node
## Runs the dungeon you're in: spawns each room's monsters as you get close,
## fires arrow slits and gas vents, springs spike plates, tracks the boss and
## what you've cleared. A cleared dungeon (boss dead) refills after Dungeons.RESET_TIME.
## Leaving keeps your progress: rooms you emptied stay empty, the rest fill up again.

var current: Dictionary = {}
var boss: Enemy = null
var state: Dictionary = {}     # dungeon id -> progress
var _arrow_t: Dictionary = {}
var _vent_t: Dictionary = {}
var _sprung: Dictionary = {}   # spike cell -> seconds until it resets


func _ready() -> void:
	Game.dungeons = self


func is_cleared(dg: Dictionary) -> bool:
	## Boss beaten and not refilled yet.
	if not state.has(dg.id):
		return false
	var s: Dictionary = state[dg.id]
	return s.cleared and Game.time - float(s.cleared_at) < Dungeons.RESET_TIME


func st(dg: Dictionary) -> Dictionary:
	if not state.has(dg.id):
		state[dg.id] = {"cleared": false, "cleared_at": -1e9, "rooms": {}, "alive": {}}
	return state[dg.id]


static func trap_damage(dg: Dictionary, mult: float) -> float:
	return (6.0 + 1.5 * (int(dg.level) - 1)) * mult


# ---------------------------------------------------------------- entering / leaving
func enter(dg: Dictionary, ignore_level: bool = false) -> bool:
	var p := Game.player
	if not ignore_level and p.level < Dungeons.MIN_LEVEL:
		Game.message("A cold voice: \"Come back when you are stronger.\"  (needs level %d)" % Dungeons.MIN_LEVEL, Color(1, 0.55, 0.45))
		return false
	var w := Game.world
	Dungeons.build(w.layout, dg)
	var s := st(dg)
	if s.cleared and Game.time - float(s.cleared_at) >= Dungeons.RESET_TIME:
		reset(dg)
	for k in s.rooms.keys():
		if s.rooms[k] != "cleared":
			s.rooms.erase(k)
	s.alive.clear()
	var ex: Vector2i = dg.exit
	var spot := ex + Vector2i(0, 1)
	for d in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 2)]:
		if w.is_walkable_static(ex + d):
			spot = ex + d
			break
	p.teleport(w.cell_pos(spot))
	current = dg
	var size_word: String = String({"small": "small", "medium": "medium-sized", "large": "GREAT"}[dg.size])
	Game.message("You enter %s — a %s dungeon (level %d)." % [Dungeons.display_name(dg), size_word, int(dg.level)], Color(0.85, 0.75, 1.0))
	if s.cleared:
		var left := ceili((Dungeons.RESET_TIME - (Game.time - float(s.cleared_at))) / 60.0)
		Game.message("It lies quiet: you cleared it. It refills in about %d min." % left, Color(0.7, 0.8, 0.9))
	else:
		Game.message("Its master waits in the deepest hall. Torches, boots, rope, a pickaxe... you may need them.", Color(0.75, 0.7, 0.9))
	return true


func leave(dg: Dictionary) -> void:
	var w := Game.world
	var e: Vector2i = dg.entrance
	Game.player.teleport(w.cell_pos(e + Vector2i(0, 2)))
	current = {}
	boss = null
	Game.message("You climb back into the daylight.", Color(0.85, 0.95, 1.0))


func reset(dg: Dictionary) -> void:
	for e in get_tree().get_nodes_in_group("dungeon_%d" % dg.id):
		e.queue_free()
	var w := Game.world
	var grid := Dungeons.build(w.layout, dg)
	var S: int = grid.S
	var org: Vector2i = dg.origin
	for y in S:
		for x in S:
			var c := org + Vector2i(x, y)
			var want: int = grid.o[y * S + x]
			if w.get_object(c) != want:
				w.set_object(c, want)
	state.erase(dg.id)


# ---------------------------------------------------------------- tick
func _process(delta: float) -> void:
	if Game.net and Game.net.in_raid_view:
		return
	var p := Game.player
	if p == null or Game.world == null:
		return
	for c in _sprung.keys():
		_sprung[c] -= delta
		if _sprung[c] <= 0.0:
			_sprung.erase(c)
			if Game.world.get_object(c) == Defs.O_SPIKE_PLATE_UP:
				Game.world.set_object(c, Defs.O_SPIKE_PLATE)
	var dg := Game.world.layout.dungeon_at(p.cell())
	current = dg
	if dg.is_empty() or p.dead:
		return
	var s := st(dg)
	for i in dg.rooms.size():
		if s.rooms.has(i):
			continue
		var rm: Dictionary = dg.rooms[i]
		var reach: float = maxf(rm.rect.size.x, rm.rect.size.y) * 0.5 + 13.0
		if Vector2(p.cell()).distance_to(Vector2(rm.center)) < reach:
			_activate(dg, i)
	_traps(dg, delta)


func _activate(dg: Dictionary, i: int) -> void:
	var s := st(dg)
	var rm: Dictionary = dg.rooms[i]
	if s.cleared and rm.type == "boss":
		s.rooms[i] = "cleared"
		return
	s.rooms[i] = "active"
	var w := Game.world
	var n := 0
	for sp in rm.spawns:
		var e := Enemy.new()
		e.kind = sp.kind
		e.level = int(sp.level)
		e.position = w.cell_pos(sp.cell)
		e.home = e.position
		e.dungeon_id = int(dg.id)
		e.elite = sp.get("elite", false)
		e.carries_key = sp.get("mini_in_keep", false)
		e.set_meta("room", i)
		w.ysort.add_child(e)
		e.add_to_group("dungeon_%d" % dg.id)
		n += 1
		if sp.get("boss", false) and rm.type == "boss":
			boss = e
	s.alive[i] = n
	if n == 0:
		s.rooms[i] = "cleared"


func on_enemy_died(e: Enemy) -> void:
	if not e.has_meta("room") or e.dungeon_id < 0:
		return
	var dg: Dictionary = Game.world.layout.dungeons[e.dungeon_id]
	var s := st(dg)
	var i: int = e.get_meta("room")
	s.alive[i] = int(s.alive.get(i, 1)) - 1
	if s.alive[i] <= 0:
		s.rooms[i] = "cleared"
	if e.is_in_group("bosses") and dg.rooms[i].type == "boss":
		_boss_down(dg, e)


func _boss_down(dg: Dictionary, e: Enemy) -> void:
	var s := st(dg)
	s.cleared = true
	s.cleared_at = Game.time
	boss = null
	var w := Game.world
	var rm: Dictionary = dg.rooms[dg.boss_room]
	var c: Vector2i = rm.center
	var spots := []
	for r in range(0, 5):
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0)]:
			var q: Vector2i = c + d + Vector2i(0, r)
			if w.is_walkable_static(q) and w.get_object(q) == 0 and not q in spots:
				spots.append(q)
	if spots.size() >= 2:
		w.set_object(spots[0], Defs.O_PORTAL)
		w.set_object(spots[spots.size() / 2], Defs.O_BOSS_CHEST)
	for m in e.summoned:
		if is_instance_valid(m) and not m.dead:
			Effect.burst(m.global_position, Color(0.7, 0.5, 1), 14.0)
			m.queue_free()
	var bonus: int = int(dg.level) * int({"small": 25, "medium": 45, "large": 80}[dg.size])
	Game.player.gain_xp(bonus)
	Game.message("%s has fallen!  DUNGEON CLEARED  (+%d xp)" % [e.def.name, bonus], Color(1, 0.85, 0.35))
	Game.message("A boss chest and an exit portal appeared.", Color(0.9, 0.75, 1))
	Effect.ring(e.global_position, Color(1, 0.85, 0.4), 90.0, 0.8)


func boss_bar() -> Dictionary:
	if boss == null or not is_instance_valid(boss) or boss.dead or current.is_empty() or boss.dungeon_id != int(current.id):
		return {}
	if boss.state in ["idle", "sleep", "returning"] and boss.hp >= boss.max_hp:
		return {}
	return {"name": boss.def.name, "hp": boss.hp, "max": boss.max_hp, "phase": boss._phase, "level": boss.level}


# ---------------------------------------------------------------- traps
func spring_trap(c: Vector2i, p: Player) -> void:
	var w := Game.world
	var dg := w.layout.dungeon_at(c)
	if dg.is_empty() or _sprung.has(c):
		return
	var t: Dictionary = Defs.obj(w.get_object(c)).dtrap
	w.set_object(c, Defs.O_SPIKE_PLATE_UP)
	_sprung[c] = 1.6
	if p.trap_immune():
		Game.float_text(p.global_position + Vector2(0, -40), "light-footed!", Color(0.7, 1, 0.8))
		return
	var dmg := trap_damage(dg, float(t.damage))
	if p.inventory.slots[Player.SLOT_BOOTS] != null:
		dmg *= 0.5   # any boots take the edge off
	Effect.burst(w.cell_pos(c), Color(0.75, 0.75, 0.8), 14.0)
	p.take_damage(dmg, null)
	if t.has("slow"):
		p.add_status("slow", float(t.slow))


func _traps(dg: Dictionary, delta: float) -> void:
	var p := Game.player
	var w := Game.world
	for at in dg.arrow_traps:
		var c: Vector2i = at[0]
		if Vector2(c).distance_to(Vector2(p.cell())) > 12.0:
			continue
		var key := c
		_arrow_t[key] = float(_arrow_t.get(key, randf_range(0.5, 2.0))) - delta
		if _arrow_t[key] <= 0.0:
			_arrow_t[key] = 2.4
			var dir := Vector2(at[1])
			var pr := Projectile.new()
			pr.team = "monster"
			pr.style = "arrow"
			pr.position = w.cell_pos(c) + Vector2(0, -8) + dir * 18.0
			pr.vel = dir * 330.0
			pr.max_range = 13.0 * World.TS
			pr.damage = trap_damage(dg, 0.8)
			pr.hit_radius = 4.0
			w.overlay.add_child(pr)
	for v in dg.vents:
		if Vector2(v).distance_to(Vector2(p.cell())) > 14.0:
			continue
		_vent_t[v] = float(_vent_t.get(v, randf_range(1.0, 4.0))) - delta
		if _vent_t[v] <= 0.0:
			_vent_t[v] = randf_range(4.5, 6.0)
			var pos := w.cell_pos(v)
			Effect.telegraph(pos, Color(0.6, 0.9, 0.3), 42.0, 0.9)
			var dmg := trap_damage(dg, 0.35)
			get_tree().create_timer(0.9).timeout.connect(func():
				if is_instance_valid(Game.world):
					Hazard.spawn(pos, 42.0, 1.8, dmg, Color(0.6, 0.9, 0.3), "monster", null))
