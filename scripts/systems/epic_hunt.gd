class_name EpicHunt
extends Node
## World event (both worlds): every ten minutes or so an EPIC monster turns up somewhere near you:
## a roaming world boss with huge health, its own unique drops and a pile of loot. You're told which
## way it is and reminded now and then; leave it alone too long and it moves on.
## Same quiet rules as the supply drop (on in a match's prep phase, off in staging / raids / practice).

const FIRST := 420.0             # seconds to the first epic
const GAP := Vector2(540, 780)   # seconds between epics
const DIST := Vector2(22, 32)    # tiles from you
const LIFETIME := 300.0          # untouched this long: it moves on
const REMIND := 45.0
const MIN_ZONE := 6              # not in the starting meadows

# kind -> where it can turn up (biomes) and "night" (only after dark)
const EPICS := {
	"forest_colossus": {"biomes": [Defs.B_FOREST, Defs.B_JUNGLE]},
	"wyvern": {"biomes": [Defs.B_FOREST, Defs.B_BEACH, Defs.B_DESERT, Defs.B_HILLS]},
	"werewolf_lord": {"biomes": [Defs.B_FOREST, Defs.B_SNOW], "night": true},
	"void_leviathan": {"biomes": [Defs.B_XENO, Defs.B_COLONY]},
	"rampant_warmech": {"biomes": [Defs.B_COLONY, Defs.B_XENO]},
}

var phase := "wait"              # wait / roaming
var timer := FIRST
var boss: Enemy = null
var _remind := REMIND


static func direction(from: Vector2i, to: Vector2i) -> String:
	return SupplyDrop.direction(from, to)


func _process(delta: float) -> void:
	match phase:
		"wait":
			if SupplyDrop.quiet_now():
				return
			timer -= delta
			if timer <= 0.0 and not start():
				timer = 30.0
		"roaming":
			if boss == null or not is_instance_valid(boss) or boss.dead:
				_next()
				return
			var engaged := boss.hp < boss.max_hp or boss.state == "chase"
			if not engaged:
				timer -= delta
			if timer <= 0.0 and Game.player != null and boss.global_position.distance_to(Game.player.global_position) > 12.0 * World.TS:
				Game.message("%s has moved on." % boss.display_name, Color(0.8, 0.8, 0.8))
				boss.queue_free()
				_next()
				return
			_remind -= delta
			if _remind <= 0.0 and not engaged and not SupplyDrop.quiet_now():
				_remind = REMIND
				var at := Game.player.cell()
				var d := int(Vector2(at).distance_to(Vector2(boss.cell())))
				if d > 10:
					Game.message("%s is %d tiles %s of you." % [boss.display_name, d, direction(at, boss.cell())], Color(1, 0.6, 0.3))


func options_at(b: int, night: bool) -> Array:
	var out := []
	for k in EPICS:
		var e: Dictionary = EPICS[k]
		if Monsters.world_of(k) != Game.world.kind:
			continue
		if b in e.biomes and (not e.get("night", false) or night):
			out.append(k)
	return out


func start(force_kind: String = "") -> bool:
	## Pick a spot near you and let an epic loose there. Returns false if nothing fits right now.
	var w := Game.world
	var p := Game.player
	var at := p.cell()
	if w.level_at(at) < MIN_ZONE and force_kind == "":
		return false
	var night := Game.daylight() < 0.35
	for attempt in 40:
		var c := at + Vector2i((Vector2.from_angle(randf() * TAU) * randf_range(DIST.x, DIST.y)).round())
		if not w.in_bounds(c) or not w.is_walkable(c):
			continue
		var opts := [force_kind] if force_kind != "" else options_at(w.get_biome(c), night)
		if opts.is_empty():
			continue
		var kind: String = opts[randi() % opts.size()]
		var md := Monsters.get_def(kind)
		boss = Spawner.spawn(kind, w.cell_pos(c), Monsters.clamp_level(md, w.level_at(c) + 2))
		boss.hostile = true
		phase = "roaming"
		timer = LIFETIME
		_remind = REMIND
		Game.message("EPIC MONSTER: %s roams %d tiles %s of you! (level %d)" % [boss.display_name, int(Vector2(at).distance_to(Vector2(c))),
			direction(at, c), boss.level], Color(1, 0.55, 0.25))
		return true
	return false


func _next() -> void:
	phase = "wait"
	timer = randf_range(GAP.x, GAP.y)
	boss = null
