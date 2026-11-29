class_name BloodPool
extends Node2D
## Blood Knight "Blood Moon": left behind by kills. Walk over it to heal;
## enemies standing in it bleed.

var life := 10.0
var _tick := 0.0


func _ready() -> void:
	z_index = -4


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var p := Game.player
	if p and not p.dead and p.global_position.distance_to(global_position) < 16.0:
		p.heal(p.max_hp * 0.08)
		Effect.burst(global_position, Color(0.9, 0.2, 0.25), 14.0)
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.dead and e.global_position.distance_to(global_position) < 22.0:
				e.poison(p.attack_damage() * 0.3 if p else 3.0, 3.0)
	queue_redraw()


func _draw() -> void:
	var a := clampf(life / 10.0, 0.2, 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.6))
	draw_circle(Vector2.ZERO, 14.0, Color(0.55, 0.05, 0.08, 0.75 * a))
	draw_circle(Vector2(-3, -2), 5.0, Color(0.85, 0.15, 0.2, 0.6 * a))
