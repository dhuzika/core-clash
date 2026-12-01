class_name UfoEvent
extends Node
## A crashed UFO wakes up: waves of aliens pour out around it. Beat every wave and the
## saucer goes silent and spills its loot (alien alloy, maybe a UFO core, a rich crate's worth).
## Started by right-clicking a crashed UFO (Player action "ufo"); one event per UFO.

const WAVES := [
	[["alien_soldier", 3], ["hive_drone", 3]],
	[["alien_soldier", 3], ["alien_brute", 1], ["xeno_stalker", 2]],
	[["alien_brute", 2], ["alien_soldier", 2], ["ufo_overseer", 1]],
]
const WAVE_GAP := 3.0

static var active := {}        # UFO cell -> UfoEvent

var cell := Vector2i.ZERO
var wave := -1
var alive: Array = []
var _gap := 1.5
var level := 20


static func start(c: Vector2i) -> bool:
	var w := Game.world
	if w == null or w.get_object(c) != Defs.O_UFO or active.has(c):
		return false
	var ev := UfoEvent.new()
	ev.cell = c
	ev.level = clampi(w.level_at(c), 17, 30)
	active[c] = ev
	w.add_child(ev)
	Game.message("The UFO hums back to life... its crew is coming out!", Color(0.6, 1.0, 0.8))
	Effect.ring(w.cell_pos(c), Color(0.6, 1.0, 0.8), 120.0, 0.8)
	return true


func _process(delta: float) -> void:
	var w := Game.world
	if w == null or not is_instance_valid(w) or w.get_object(cell) != Defs.O_UFO:
		_end()
		return
	alive = alive.filter(func(e): return is_instance_valid(e) and not e.dead)
	if not alive.is_empty():
		return
	_gap -= delta
	if _gap > 0.0:
		return
	_gap = WAVE_GAP
	wave += 1
	if wave >= WAVES.size():
		_victory()
		return
	_spawn_wave(WAVES[wave])


func _spawn_wave(list: Array) -> void:
	var w := Game.world
	var at := w.cell_pos(cell)
	Game.message("Wave %d / %d!" % [wave + 1, WAVES.size()], Color(0.6, 1.0, 0.8))
	Effect.burst(at, Color(0.6, 1.0, 0.8), 70.0)
	for entry in list:
		for i in int(entry[1]):
			var spot := at
			for attempt in 12:
				var cand := at + Vector2.from_angle(randf() * TAU) * randf_range(70.0, 150.0)
				if w.is_walkable(w.world_to_cell(cand)):
					spot = cand
					break
			var e := Spawner.spawn(String(entry[0]), spot, level)
			e.home = spot          # they stay to guard the ship (no despawning)
			e.hostile = true
			e.engage()
			alive.append(e)


func _victory() -> void:
	var w := Game.world
	var at := w.cell_pos(cell)
	Game.message("The UFO goes silent. Its cargo spills out!", Color(0.6, 1.0, 0.8))
	Effect.burst(at, Color(0.8, 1.0, 0.9), 90.0)
	w.set_object(cell, Defs.O_UFO_DEAD)
	var loot := [["alien_alloy", randi_range(4, 7)]]
	if randf() < 0.5:
		loot.append(["ufo_core", 1])
	loot.append_array(w._roll_scifi_loot(level, true))
	for g in loot:
		w.spawn_drop(cell + Vector2i(randi_range(-1, 1), randi_range(1, 2)), String(g[0]), int(g[1]))
	_end()


func _end() -> void:
	active.erase(cell)
	queue_free()
