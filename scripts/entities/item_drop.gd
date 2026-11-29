class_name ItemDrop
extends Node2D
## A pile of items lying on a tile. Walk onto it to pick it up.

var item_id := ""
var count := 1
var cell := Vector2i.ZERO


func _ready() -> void:
	var s := Sprite2D.new()
	s.texture = Items.icon(item_id)
	s.scale = Vector2(0.75, 0.75)
	add_child(s)
