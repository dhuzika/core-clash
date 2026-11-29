class_name Tornado
extends Node2D
## Sylph's Cyclone: pulls enemies in and spins them for 4s, then flings them away.

var kit: ArcherKit
var life := 4.0
var radius := 110.0
var _tick := 0.0
var _t := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 5


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	var p := kit.p if is_instance_valid(kit) else null
	if p == null:
		queue_free()
		return
	for e in Skills.in_circle(global_position, radius, kit.p.team):
		var to: Vector2 = global_position - e.global_position
		var swirl := to.orthogonal().normalized() * 50.0
		e.global_position += (to.normalized() * 70.0 + swirl) * delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		for e in Skills.in_circle(global_position, radius * 0.6, kit.p.team):
			Skills.hit(p, e, 0.35, {"class": ""})
	if life <= 0.0:
		for e in Skills.in_circle(global_position, radius, kit.p.team):
			Skills.hit(p, e, 0.8, {"class": ""})
			if is_instance_valid(e) and not e.dead:
				kit._knock(e, (e.global_position - global_position).normalized(), 280.0)
		Effect.ring(global_position, Orders.ORDERS.sylph.color, radius, 0.4)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for k in 7:
		var y := -k * 9.0
		var w := 10.0 + k * 6.0
		var a := _t * (6.0 + k) + k
		draw_set_transform(Vector2(sin(a) * 4.0, y), 0, Vector2(1, 0.35))
		draw_arc(Vector2.ZERO, w, a, a + PI * 1.4, 18, Color(0.75, 1.0, 0.9, 0.75), 3.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.75))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(0.6, 1.0, 0.8, 0.25), 1.5)
	draw_set_transform(Vector2.ZERO)
