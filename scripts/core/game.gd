extends Node
## Global game state and settings (autoload "Game").
## Every timer and size lives here so it's easy to tweak while testing.

const TILE := 16
const WORLD_W := 1536
const WORLD_H := 1536
const DAY_LENGTH := 720.0  # seconds for a full day + night cycle

var world_seed: int = 0
var world_kind := "medieval"   # the world new maps are made in (the class you pick decides it)
var skip_class_select := false
var creative := false        # creative mode: F1 panel, T teleport, cheats
var cheats: Dictionary = {}  # god, no_cd, fly, fast, free_craft, no_spawns, time_speed
var time: float = 0.0

# Shortcuts to the main pieces, set by main.gd.
var world: World
var player: Player
var hud: Hud
var dungeons: DungeonManager
var match_mgr: Node = null   # MatchManager during a 1v1 (null in single player)
var net: Node = null         # NetSync during a 1v1


func swap_world(kind: String) -> void:
	## Replace the current map with a fresh one of another world (same seed), and put the player at its spawn.
	if world == null or world.kind == kind:
		world_kind = kind
		return
	world_kind = kind
	var old: World = world
	var main := old.get_parent()
	var p := player
	for c in get_tree().get_nodes_in_group("allies"):
		c.queue_free()
	if p and p.get_parent() == old.ysort:
		old.ysort.remove_child(p)
	var w := World.new()
	w.name = "World"
	old.name = "OldWorld"
	main.add_child(w)
	main.move_child(w, old.get_index())
	world = w
	old.queue_free()
	w.generate(world_seed, WORLD_W, WORLD_H, kind)
	if p:
		w.ysort.add_child(p)
		p.global_position = w.cell_pos(w.spawn_cell)
		p.respawn_point = Vector2.INF
		var cam := p.get_viewport().get_camera_2d() if p.get_viewport() else null
		if cam:
			cam.reset_smoothing()
	if dungeons:
		dungeons.current = {}
		dungeons.state = {}
	if hud:
		hud.rebind_world()


func in_match() -> bool:
	return match_mgr != null and match_mgr.phase != "lobby"
var entities: Node2D

var _light_tex: Texture2D


func _ready() -> void:
	_setup_input()
	randomize()
	world_seed = randi() % 1000000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			world_seed = int(a.substr(7))
		if a.begins_with("--world="):   # start (or preview) in another world, e.g. --world=scifi
			world_kind = a.substr(8)
	time = DAY_LENGTH * 7.0 / 24.0  # start at 07:00


func _process(delta: float) -> void:
	time += delta * float(cheats.get("time_speed", 1.0))


# ------------------------------------------------------------- day / night
func hour() -> float:
	return fmod(time, DAY_LENGTH) / DAY_LENGTH * 24.0


func day() -> int:
	return int(time / DAY_LENGTH) + 1


func daylight() -> float:
	var h := hour()
	if h < 5.0 or h >= 20.0:
		return 0.0
	if h < 7.0:
		return (h - 5.0) / 2.0
	if h < 18.0:
		return 1.0
	return 1.0 - (h - 18.0) / 2.0


func is_night() -> bool:
	var h := hour()
	return h >= 19.5 or h < 5.0


func clock_text() -> String:
	var h := hour()
	return "Day %d   %02d:%02d" % [day(), int(h), int(fmod(h, 1.0) * 60.0)]


# ------------------------------------------------------------- helpers
func light_texture() -> Texture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 256
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_light_tex = t
	return _light_tex


func float_text(pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	if entities == null:
		return
	if net and net.is_host:
		net.queue_fx(["text", pos, text, color])
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.position = pos - Vector2(10, 6)
	l.z_index = 50
	entities.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------- messages
func message(text: String, color: Color = Color(1, 1, 1)) -> void:
	if hud:
		hud.message(text, color)


# ------------------------------------------------------------- input map
func _setup_input() -> void:
	_add_keys("ability_0", [KEY_Q])
	_add_keys("ability_1", [KEY_W])
	_add_keys("ability_2", [KEY_E])
	_add_keys("ability_3", [KEY_R])
	_add_keys("stop", [KEY_S])
	_add_keys("mount", [KEY_F])
	_add_keys("jump", [KEY_SPACE])
	_add_keys("attack_move", [KEY_A, KEY_X])
	_add_keys("crafting", [KEY_B])
	_add_keys("quick_potion", [KEY_G])
	_add_keys("all_potions", [KEY_C])
	_add_keys("creative_panel", [KEY_F1])
	_add_keys("creative_teleport", [KEY_T])
	_add_keys("skills", [KEY_TAB, KEY_K])
	_add_keys("cancel", [KEY_ESCAPE])


func _add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
