class_name MirageSnare
extends Node2D
## Trickster's Mirage Snare: a little lantern-imp that drifts after the nearest enemy
## and bursts on touch, blinding everything nearby for 20s (bosses 8s).

const BLIND := 20.0
const BOSS_BLIND := 8.0
const PLAYER_BLIND := 4.0   # a blinded player can't use skills and misses half their attacks
var kit: ArcherKit
var life := 20.0
var _t := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 22


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	if life <= 0.0 or not is_instance_valid(kit):
		queue_free()
		return
	var best: Creature = null
	var bd := 420.0
	for e in Skills._enemies(kit.p.team):
		var dist := global_position.distance_to(e.global_position)
		if dist < bd:
			bd = dist
			best = e
	if best != null:
		global_position = global_position.move_toward(best.global_position, 230.0 * delta)
		if bd < 26.0 + best.radius:
			burst()
			return
	queue_redraw()


func burst() -> void:
	Effect.burst(global_position, Color(0.8, 0.5, 1.0), 100.0)
	Effect.ring(global_position, Color(0.9, 0.7, 1.0), 100.0, 0.6)
	var n := 0
	for e in Skills.in_circle(global_position, 100.0, kit.p.team):
		var boss: bool = e is Enemy and e.def.get("traits", {}).has("boss")
		e.add_status("blind", PLAYER_BLIND if e is Player else (BOSS_BLIND if boss else BLIND))
		e.add_status("root", 2.0)
		Skills.hit(kit.p, e, 2.5, {"class": ""})
		n += 1
	Game.message("The snare bursts! %d enem%s blinded." % [n, "y" if n == 1 else "ies"], Color(0.85, 0.6, 1))
	queue_free()


func _draw() -> void:
	var bob := sin(_t * 4.0) * 3.0
	for r in [14.0, 10.0]:
		draw_circle(Vector2(0, -14 + bob), r, Color(0.8, 0.5, 1.0, 0.12))
	draw_circle(Vector2(0, -14 + bob), 5.0, Color(1, 0.85, 1, 0.95))
	draw_line(Vector2(0, -20 + bob), Vector2(0, -26 + bob), Color(0.6, 0.45, 0.3), 2.0)
	draw_circle(Vector2(-2, -15 + bob), 1.0, Color(0.2, 0.1, 0.3))
	draw_circle(Vector2(2, -15 + bob), 1.0, Color(0.2, 0.1, 0.3))
