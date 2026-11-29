class_name FairyCourt
extends Node2D
## Sylph's Fairy Court: a ring of fairies for 10s. Inside it you heal; fairies shoot enemies near it.

var kit: ArcherKit
var life := 14.0
var radius := 120.0
var _shot := 0.0
var _t := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = -4


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	var p := kit.p if is_instance_valid(kit) else null
	if p == null or life <= 0.0:
		queue_free()
		return
	if p.global_position.distance_to(global_position) <= radius:
		p.heal_quiet(p.max_hp * 0.05 * delta)
	_shot -= delta
	if _shot <= 0.0:
		_shot = 0.45
		var es := Skills.in_circle(global_position, radius + 60.0, kit.p.team)
		if not es.is_empty():
			var e: Creature = es[randi() % es.size()]
			var from := global_position + Vector2.from_angle(randf() * TAU) * radius
			var d := {"class": "", "mult": 0.5, "speed": 420.0, "range": radius * 2.5, "style": "orb"}
			if p.has_milestone("will_o_wisp"):
				d["blind"] = 2.0
			var pr := Skills.fire_shot(p, d, (e.global_position - from).normalized(), Color(1, 0.75, 1), from, 0, [])
			if d.has("blind"):
				pr.effect = {"blind": 2.0}
	queue_redraw()


func _draw() -> void:
	var fade := clampf(life, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.75))
	draw_circle(Vector2.ZERO, radius, Color(1, 0.8, 1, 0.08 * fade))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(1, 0.8, 1, 0.6 * fade), 2.0)
	for k in 8:
		var a := _t * 0.8 + k * TAU / 8.0
		var pt := Vector2(cos(a), sin(a)) * radius
		draw_circle(pt, 5.0, Color(1, 0.9, 1, 0.9 * fade))
		draw_circle(pt, 9.0, Color(1, 0.7, 1, 0.25 * fade))
	draw_set_transform(Vector2.ZERO)
