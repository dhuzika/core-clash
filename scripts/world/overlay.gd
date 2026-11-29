class_name Overlay
extends Node2D
## Draws on top of the map: red square on your target, a ghost of the building
## you're about to place, and a thin square under the mouse.

var _target_tex: Texture2D = load("res://assets/target.png")
var _hover_tex: Texture2D = load("res://assets/hover.png")
var _items_tex: Dictionary = {}


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var p := Game.player
	var w := Game.world
	if p == null or p.dead:
		return
	if p.target != null and is_instance_valid(p.target):
		var tp := p.target.global_position
		draw_set_transform(tp, 0, Vector2(1, 0.55))
		draw_arc(Vector2.ZERO, p.target.radius + 6.0, 0, TAU, 32, Color(1, 0.2, 0.2, 0.9), 2.0)
		draw_set_transform(Vector2.ZERO)
	if p.amove_armed:
		draw_set_transform(p.global_position, 0, Vector2(1, 0.75))
		draw_arc(Vector2.ZERO, Player.ATTACK_RANGE + 16.0, 0, TAU, 48, Color(1, 0.35, 0.3, 0.8), 1.5)
		draw_arc(Vector2.ZERO, Player.AMOVE_ACQUIRE, 0, TAU, 64, Color(1, 0.35, 0.3, 0.35), 1.0)
		draw_set_transform(Vector2.ZERO)
	if Game.hud and Game.hud.mouse_over_ui():
		return
	var c := w.world_to_cell(get_global_mouse_position())
	var top_left := Vector2(c * World.TS)
	var build := p.selected_build_item()
	if build.is_empty():
		return
	var ok := World.dist(p.cell(), c) <= Player.BUILD_RANGE and w.can_place(c, build)
	var col := Color(0.5, 1, 0.5, 0.6) if ok else Color(1, 0.35, 0.35, 0.6)
	var id: String = p.inventory.slots[p.selected]["id"]
	draw_texture_rect(Items.icon(id), Rect2(top_left, Vector2(32, 32)), false, col)
	draw_texture(_hover_tex, top_left, col)
