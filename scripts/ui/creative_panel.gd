class_name CreativePanel
extends PanelContainer
## Creative mode (F1): test anything. Turned on from the class screen or with --creative.
##   Player    level, order points, weapon levels, skills, god mode, cooldowns, fly...
##   Items     every item, searchable — click for a full stack
##   Creatures spawn anything at any level
##   World     time of day + speed, teleport to biomes / structures, kill all, spawns on/off
## T teleports you to the mouse.

var _tab := "player"
var _body: VBoxContainer
var _search := ""
var _cat := "All"
var _spawn_level := 10


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.1, 0.97)
	sb.border_color = Color(0.4, 0.9, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)
	position = Vector2(20, 20)
	custom_minimum_size = Vector2(920, 640)
	var vb := VBoxContainer.new()
	add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	var title := Label.new()
	title.text = "CREATIVE MODE   (F1 close · T teleport to mouse)"
	title.add_theme_color_override("font_color", Color(0.5, 1, 0.7))
	title.add_theme_font_size_override("font_size", 18)
	top.add_child(title)
	for t in [["player", "Player"], ["items", "Items"], ["creatures", "Creatures"], ["world", "World"]]:
		var b := Button.new()
		b.text = t[1]
		b.pressed.connect(func(): _tab = t[0]; refresh())
		top.add_child(b)
	var close := Button.new()
	close.text = " X "
	close.pressed.connect(func(): visible = false)
	top.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(900, 580)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_body)
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


func refresh() -> void:
	for c in _body.get_children():
		c.queue_free()
	match _tab:
		"player": _player_tab()
		"items": _items_tab()
		"creatures": _creatures_tab()
		"world": _world_tab()


# ---------------------------------------------------------------- helpers
func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	_body.add_child(r)
	return r


func _btn(parent: Node, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(f)
	parent.add_child(b)
	return b


func _head(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.6, 1, 0.75))
	_body.add_child(l)


func _toggle(parent: Node, key: String, text: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = Game.cheats.get(key, false)
	c.toggled.connect(func(on): Game.cheats[key] = on)
	parent.add_child(c)


# ---------------------------------------------------------------- player
func _player_tab() -> void:
	var p := Game.player
	_head("Cheats")
	var r1 := _row()
	_toggle(r1, "god", "God mode")
	_toggle(r1, "no_cd", "No cooldowns")
	var r2 := _row()
	_toggle(r2, "fly", "Fly (walk through anything)")
	_toggle(r2, "fast", "Fast move")
	_toggle(r2, "free_craft", "Free crafting")
	_head("Level  (now %d — knight points left: %d)" % [p.level, p.knight_points()])
	var r3 := _row()
	for lv in [1, 10, 25, 50, 75, 100]:
		_btn(r3, "Level %d" % lv, func(): set_level(lv); refresh())
	_btn(r3, "+1", func(): set_level(p.level + 1); refresh())
	var cr := _row()
	_btn(cr, "Play as Knight", func(): p.become_class("knight"); refresh())
	_btn(cr, "Play as Archer", func(): p.become_class("archer"); refresh())
	_btn(cr, "Play as Mage", func(): p.become_class("mage"); refresh())
	_btn(cr, "Play as Alien", func(): Game.swap_world("scifi"); p.become_class("alien"); refresh())
	_btn(cr, "Play as Android", func(): Game.swap_world("scifi"); p.become_class("android"); refresh())
	_btn(cr, "Play as Human", func(): Game.swap_world("scifi"); p.become_class("human"); refresh())
	_head("%s Orders  (sets points directly, ignores the main-order rule)" % p.class_title())
	for o in p.orders:
		var r := _row()
		var l := Label.new()
		l.text = "%s: %d" % [Orders.ORDERS[o].name, p.orders[o]]
		l.custom_minimum_size = Vector2(220, 0)
		l.add_theme_color_override("font_color", Orders.ORDERS[o].color)
		r.add_child(l)
		for n in [0, 5, 10, 20, 25, 50, 75]:
			_btn(r, str(n), func(): set_order(o, n); refresh())
		if o == "elemental":
			for el in Orders.ELEMENTS:
				_btn(r, Orders.ELEMENT_NAMES[el], func(): p.element = el; p._ult_cd = 0.0; Game.message("Element set to %s." % Orders.ELEMENT_NAMES[el], Orders.ELEMENT_COLORS[el]); refresh())
	_head("Weapons + skills")
	var r4 := _row()
	_btn(r4, "Max all weapon levels", func():
		for cls in Skills.ALL_CLASSES:
			p.gain_weapon_xp(cls, 999999)
		refresh())
	_btn(r4, "Unlock every weapon skill", func():
		for id in Skills.DEFS:
			p.skills_owned[id] = true
		Game.message("All weapon skills unlocked (Tab to put them on Q/W/E).", Color(0.5, 1, 0.7)))
	_btn(r4, "Max skill upgrades", func():
		for id in Skills.DEFS:
			p.skills_owned[id] = true
			if Skills.DEFS[id].kind != "passive":
				p.skill_ranks[id] = Skills.MAX_RANK
		Game.message("Every active skill at rank 3.", Color(0.5, 1, 0.7)))
	_head("Body")
	var r5 := _row()
	_btn(r5, "Full heal", func(): p.hp = p.max_hp)
	_btn(r5, "Full food", func(): p.food = Player.MAX_FOOD)
	_btn(r5, "Clear statuses", func(): p.status.clear())
	_btn(r5, "Empty backpack", func():
		for i in p.inventory.bag_indices():
			p.inventory.slots[i] = null
		p.inventory.changed.emit())


func set_level(lv: int) -> void:
	var p := Game.player
	p.level = clampi(lv, 1, 200)
	p.xp = 0
	p._apply_level_stats()
	p.hp = p.max_hp


func set_order(o: String, n: int) -> void:
	var p := Game.player
	var spent := 0
	for k in p.orders:
		if k != o:
			spent += int(p.orders[k])
	if p.level < spent + n:
		set_level(spent + n)
	p.orders[o] = n
	p._apply_level_stats()
	p._ult_cd = 0.0
	p._sync_companions()
	p.update_look()


# ---------------------------------------------------------------- items
func _items_tab() -> void:
	var r := _row()
	var grid_holder := VBoxContainer.new()
	var search := LineEdit.new()
	search.placeholder_text = "search items..."
	search.text = _search
	search.custom_minimum_size = Vector2(260, 0)
	search.text_changed.connect(func(t): _search = t; _fill_items(grid_holder))
	r.add_child(search)
	for c in ["All"] + Hud.CRAFT_CATS.slice(1):
		_btn(r, c, func(): _cat = c; _fill_items(grid_holder))
	var hint := Label.new()
	hint.text = "Click an item for a full stack."
	_body.add_child(hint)
	_body.add_child(grid_holder)
	_fill_items(grid_holder)
	search.grab_focus.call_deferred()


func _fill_items(holder: Node) -> void:
	for c in holder.get_children():
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 16
	holder.add_child(grid)
	var ids := Items.defs.keys()
	ids.sort()
	for id in ids:
		var nm := Items.name_of(id)
		if _search != "" and not nm.to_lower().contains(_search.to_lower()):
			continue
		if _cat != "All" and Hud.craft_category(id) != _cat:
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(50, 50)
		b.icon = Items.icon(id)
		b.expand_icon = true
		b.tooltip_text = Items.describe(id)
		b.pressed.connect(func():
			Game.player.inventory.add(id, Items.max_stack(id))
			Game.message("+%d %s" % [Items.max_stack(id), nm], Color(0.5, 1, 0.7)))
		grid.add_child(b)


# ---------------------------------------------------------------- creatures
func _creatures_tab() -> void:
	var r := _row()
	var l := Label.new()
	l.text = "Level (clamped to each creature's range):"
	r.add_child(l)
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = 100
	spin.value = _spawn_level
	spin.value_changed.connect(func(v): _spawn_level = int(v))
	r.add_child(spin)
	_btn(r, "Kill all monsters", kill_all)
	var grid := GridContainer.new()
	grid.columns = 4
	_body.add_child(grid)
	var kinds := Monsters.MONSTERS.keys()
	kinds.sort_custom(func(a, b): return Monsters.MONSTERS[a].lvl[0] < Monsters.MONSTERS[b].lvl[0])
	for k in kinds:
		var d: Dictionary = Monsters.MONSTERS[k]
		var b := Button.new()
		b.text = "%s  (%d-%d)" % [d.name, d.lvl[0], d.lvl[1]]
		b.custom_minimum_size = Vector2(215, 34)
		b.pressed.connect(func(): spawn(k))
		grid.add_child(b)


func spawn(kind: String) -> Enemy:
	var p := Game.player
	var pos := p.global_position + Vector2.from_angle(randf() * TAU) * 110.0
	var e := Spawner.spawn(kind, pos, _spawn_level)
	return e


func kill_all() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()


# ---------------------------------------------------------------- world
func _world_tab() -> void:
	_head("Time  (now %s)" % Game.clock_text())
	var r1 := _row()
	for t in [["Morning", 7.0], ["Noon", 12.0], ["Evening", 19.0], ["Midnight", 0.0]]:
		_btn(r1, t[0], func(): Game.time = floorf(Game.time / Game.DAY_LENGTH) * Game.DAY_LENGTH + Game.DAY_LENGTH * float(t[1]) / 24.0; refresh())
	for sp in [1.0, 5.0, 20.0]:
		_btn(r1, "x%d speed" % int(sp), func(): Game.cheats["time_speed"] = sp)
	_head("Monsters")
	var r2 := _row()
	_toggle(r2, "no_spawns", "Stop natural spawns")
	_btn(r2, "Kill all monsters", kill_all)
	_head("Teleport to a biome")
	var r3 := _row()
	for b in ["forest", "beach", "jungle", "desert", "snow", "hills", "volcano", "cave"]:
		_btn(r3, b.capitalize(), func(): DebugTools._goto(b); visible = false)
	_head("Dungeons  (Enter ignores the level-20 rule)")
	for dg in Game.world.layout.dungeons:
		var r := _row()
		var l := Label.new()
		l.text = "%s  (%s, level %d)" % [Dungeons.display_name(dg), dg.size, int(dg.level)]
		l.custom_minimum_size = Vector2(330, 0)
		r.add_child(l)
		_btn(r, "Go to entrance", func(): Game.player.teleport(Game.world.cell_pos(dg.entrance + Vector2i(0, 2))); visible = false)
		_btn(r, "Enter", func(): Game.dungeons.enter(dg, true); visible = false)
		_btn(r, "Boss room", func():
			Game.dungeons.enter(dg, true)
			var rm: Dictionary = dg.rooms[dg.boss_room]
			Game.player.teleport(Game.world.cell_pos(rm.center + Vector2i(0, rm.rect.size.y / 2 - 2)), true)
			visible = false)
	_head("Teleport to a structure")
	var grid := GridContainer.new()
	grid.columns = 5
	_body.add_child(grid)
	var types := {}
	for q in Game.world.layout.pois:
		types[q.type] = true
	var tl := types.keys()
	tl.sort()
	for t in tl:
		var b := Button.new()
		b.text = String(t).replace("_", " ")
		b.custom_minimum_size = Vector2(170, 30)
		b.pressed.connect(func(): teleport_to_structure(t); visible = false)
		grid.add_child(b)
	_btn(_row(), "Back to spawn", func(): Game.player.teleport(Game.world.cell_pos(Game.world.spawn_cell)); visible = false)


func teleport_to_structure(t: String) -> void:
	var p := Game.player
	var w := Game.world
	var best: Dictionary = {}
	for q in w.layout.pois:
		if q.type == t and (best.is_empty() or Vector2(q.cell).distance_to(Vector2(p.cell())) < Vector2(best.cell).distance_to(Vector2(p.cell()))):
			best = q
	if best.is_empty():
		return
	for r in 12:
		var c: Vector2i = best.cell + Vector2i(0, 4 + r)
		if w.is_walkable_static(c):
			p.teleport(w.cell_pos(c))
			return
