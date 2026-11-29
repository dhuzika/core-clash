class_name DayNight
extends CanvasModulate
## Tints the world by time of day.

const DAY := Color(1, 1, 1)
const NIGHT := Color(0.18, 0.2, 0.36)
const CAVE := Color(0.17, 0.15, 0.19)


func _process(_delta: float) -> void:
	var dl := Game.daylight()
	var in_cave := Game.player != null and Game.world != null and Game.world.is_cave(Game.player.cell())
	if in_cave:
		dl = 0.0
	color = CAVE if in_cave else NIGHT.lerp(DAY, dl)
	# lights only matter in the dark; in daylight they'd just wash colours out
	for l in get_tree().get_nodes_in_group("world_lights"):
		l.energy = float(l.get_meta("base_energy", 1.0)) * (1.0 - dl)
		l.visible = dl < 0.99
