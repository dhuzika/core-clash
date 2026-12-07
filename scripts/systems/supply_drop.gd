class_name SupplyDrop
extends Node
## Sci-fi world event: every few minutes a supply pod comes down somewhere near you.
## You get a warning with the direction, it crashes ~10s later with guards around it,
## and the pod is a military supply crate (rich loot, always a piece of gear).
## Not looted within a few minutes: it's picked up by someone else.
## Off in the practice modes, a match's staging / raid (on during its prep) and underground.

const FIRST := 150.0          # seconds to the first drop
const GAP := Vector2(300, 450)   # seconds between drops
const WARN := 10.0            # warning -> crash
const LIFETIME := 240.0       # a crashed pod stays this long
const DIST := Vector2(18, 30)    # tiles from you
const REMIND := 30.0

const GUARDS := {
	Defs.B_COLONY: [["scavenger", 2, 0], ["scav_gunner", 1, 0], ["security_android", 1, 9], ["sentry_turret", 1, 12]],
	Defs.B_XENO: [["alien_soldier", 2, 0], ["xeno_stalker", 1, 20], ["alien_brute", 1, 22], ["void_skitter", 2, 0]],
}

var phase := "wait"           # wait / incoming / down
var timer := FIRST
var cell := Vector2i.ZERO
var guards: Array = []
var _remind := REMIND


static func blocked() -> bool:
	return Game.world == null or Game.world.kind != "scifi" or quiet_now()


static func quiet_now() -> bool:
	## World events stay away from the practice modes, a match's staging / raid (the prep phase is the
	## match's survival part: events run there), underground, and when you're down.
	var p := Game.player
	if p == null or p.dead or Game.world == null:
		return true
	if RaidMode.current != null or ArenaMode.current != null:
		return true
	if Game.match_mgr != null and is_instance_valid(Game.match_mgr) and Game.in_match() and Game.match_mgr.phase != "prep":
		return true
	if Game.net and Game.net.in_raid_view:
		return true
	return p.global_position.x >= Game.world.layout.W * World.TS   # caves / dungeons sit east of the map


static func direction(from: Vector2i, to: Vector2i) -> String:
	var v := Vector2(to - from)
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	return names[posmod(int(round(v.angle() / (PI / 4.0))), 8)]


func _process(delta: float) -> void:
	var w := Game.world
	match phase:
		"wait":
			if blocked():
				return
			timer -= delta
			if timer <= 0.0:
				if not start():
					timer = 20.0   # no good spot right now: try again soon
		"incoming":
			timer -= delta
			if timer <= 0.0:
				_crash()
		"down":
			timer -= delta
			if w.get_object(cell) != Defs.O_SUPPLY_CRATE_RICH:   # looted
				Game.message("Supply drop secured!", Color(0.5, 1, 0.6))
				_next()
				return
			if timer <= 0.0:
				w.set_object(cell, 0)
				Game.message("Someone else got to the supply drop first.", Color(0.8, 0.8, 0.8))
				_next()
				return
			_remind -= delta
			if _remind <= 0.0 and not blocked():
				_remind = REMIND
				var p := Game.player
				var d := int(Vector2(p.cell()).distance_to(Vector2(cell)))
				if d > 6:
					Game.message("The supply drop is %d tiles %s of you." % [d, direction(p.cell(), cell)], Color(1, 0.85, 0.4))


func start() -> bool:
	## Pick a landing spot near you and announce it. Returns false if there's no open ground.
	var w := Game.world
	var p := Game.player
	var at := p.cell()
	for attempt in 40:
		var c := at + Vector2i((Vector2.from_angle(randf() * TAU) * randf_range(DIST.x, DIST.y)).round())
		if not w.in_bounds(c) or not w.is_walkable(c) or w.get_object(c) != 0:
			continue
		var b := w.get_biome(c)
		if b != Defs.B_COLONY and b != Defs.B_XENO:
			continue
		cell = c
		phase = "incoming"
		timer = WARN
		Effect.telegraph(w.cell_pos(c), Color(1, 0.8, 0.3), 60.0, WARN)
		Game.message("SUPPLY DROP incoming, %d tiles %s of you! It'll be guarded." % [int(Vector2(at).distance_to(Vector2(c))), direction(at, c)],
			Color(1, 0.85, 0.3))
		return true
	return false


func _crash() -> void:
	var w := Game.world
	var pos := w.cell_pos(cell)
	w.set_object(cell, Defs.O_SUPPLY_CRATE_RICH)
	Effect.burst(pos, Color(1, 0.75, 0.3), 70.0)
	Effect.ring(pos, Color(1, 0.9, 0.5), 110.0, 0.7)
	for e in Skills.in_circle(pos, 40.0, "drop"):   # don't stand under it
		e.take_damage(15.0, null)
	var lvl := w.level_at(cell)
	guards.clear()
	for g in GUARDS.get(w.get_biome(cell), GUARDS[Defs.B_COLONY]):
		if lvl < int(g[2]):
			continue
		for i in int(g[1]):
			var spot := pos
			for attempt in 12:
				var cand := pos + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 110.0)
				if w.is_walkable(w.world_to_cell(cand)):
					spot = cand
					break
			var md := Monsters.get_def(String(g[0]))
			var e := Spawner.spawn(String(g[0]), spot, Monsters.clamp_level(md, lvl))
			e.home = pos
			guards.append(e)
	phase = "down"
	timer = LIFETIME
	_remind = REMIND
	Game.message("The supply drop has landed! %d guards around it." % guards.size(), Color(1, 0.85, 0.3))


func _next() -> void:
	phase = "wait"
	timer = randf_range(GAP.x, GAP.y)
	guards.clear()
