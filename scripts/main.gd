extends Node2D
## Builds the game: world, player, lighting, spawner, HUD.


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.05, 0.05, 0.06))
	if _preview_mode():
		return
	var t0 := Time.get_ticks_msec()
	var world := World.new()
	world.name = "World"
	add_child(world)
	Game.world = world
	world.generate(Game.world_seed, Game.WORLD_W, Game.WORLD_H)
	print("World seed %d generated in %d ms" % [Game.world_seed, Time.get_ticks_msec() - t0])

	var player := Player.new()
	player.name = "Player"
	Game.player = player
	world.ysort.add_child(player)
	player.global_position = world.cell_pos(world.spawn_cell)

	add_child(DayNight.new())
	add_child(Spawner.new())
	add_child(DungeonManager.new())
	add_child(DefenseManager.new())
	add_child(MatchManager.new())

	var hud := Hud.new()
	Game.hud = hud
	add_child(hud)
	Game.message("Welcome! Right click to move / attack / gather. Q W E R = abilities. Left click = inspect. B = crafting, Tab = skill trees, H = drink a potion.", Color(1, 0.9, 0.6))


func _preview_mode() -> bool:
	## Map preview tool (see scripts/tools/map_preview.gd): render and quit, no game.
	var args := OS.get_cmdline_user_args()
	var seeds := [Game.world_seed]
	for a in args:
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(","))
	for a in args:
		if a.begins_with("--preview-map="):
			MapPreview.overview(seeds, a.substr(14))
			get_tree().quit()
			return true
		if a.begins_with("--preview-area="):
			MapPreview.area(Game.world_seed, a.substr(15))
			get_tree().quit()
			return true
		if a.begins_with("--preview-full="):
			MapPreview.full(Game.world_seed, a.substr(15))
			get_tree().quit()
			return true
	return false
