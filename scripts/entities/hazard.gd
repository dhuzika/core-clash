class_name Hazard
extends Node2D
## A lingering cloud on the floor (spores, death mist, venom). Hurts everyone
## not on the team that made it, every half second. Poison-immune creatures ignore it.

var radius := 48.0
var time := 4.0
var dps := 10.0
var color := Color(0.6, 0.9, 0.3)
var team := "monster"
var owner_creature: Creature
var _tick := 0.3
var _t := 0.0
var _life := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = -4
	_life = time


func _process(delta: float) -> void:
	_t += delta
	time -= delta
	if time <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		for cr in get_tree().get_nodes_in_group("creatures"):
			if cr.dead or cr.team == team or cr.disguised or cr.poison_immune():
				continue
			if ((cr.global_position - global_position) * Vector2(1, 1.33)).length() <= radius + cr.radius:
				var src: Creature = owner_creature if is_instance_valid(owner_creature) else null
				cr.take_damage(dps * 0.5, src)
	queue_redraw()


func _draw() -> void:
	var fade := clampf(minf(time, _life - time + 0.3) / 0.6, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.75))
	draw_circle(Vector2.ZERO, radius, Color(color, 0.22 * fade))
	for k in 6:
		var a := _t * 0.6 + k * TAU / 6.0
		var p := Vector2(cos(a), sin(a)) * radius * (0.45 + 0.2 * sin(_t * 2.0 + k))
		draw_circle(p, radius * 0.35, Color(color.lightened(0.2), 0.16 * fade))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(color, 0.55 * fade), 1.5)
	draw_set_transform(Vector2.ZERO)


static func spawn(at: Vector2, r: float, t: float, damage_per_s: float, col: Color, team_name: String, owner: Creature) -> Hazard:
	var h := Hazard.new()
	h.position = at
	h.radius = r
	h.time = t
	h.dps = damage_per_s
	h.color = col
	h.team = team_name
	h.owner_creature = owner
	Game.world.overlay.add_child(h)
	return h
