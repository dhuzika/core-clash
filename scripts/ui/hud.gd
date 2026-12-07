class_name Hud
extends CanvasLayer
## Tibia-style layout: game view on the left, side panel on the right with
## minimap, stats, equipment and backpack. Hotbar along the bottom of the game
## view, message log above it, crafting window on B, skill trees on Tab, G drinks a healing potion, C drinks one of every potion.

const PANEL_W := 320
const BOTTOM_H := 58  # height of the ability bar along the bottom
const MINIMAP_ZOOM := 3  # screen pixels per tile on the minimap

var cursor_item: Variant = null
var skills_panel: SkillsPanel

var _root: Control
var _panel: PanelContainer
var _slots: Array[SlotUI] = []
var _bag_grid: GridContainer
var _bag_count := -1
var _bag_cat := "All"
var _bag_shown: Array = []
const BAG_CATS := [["All", "All"], ["Weapons & Tools", "Tools"], ["Armor", "Armor"], ["Building", "Build"],
	["Traps & Defenses", "Defense"], ["Consumables", "Use"], ["Materials", "Mats"], ["PvP", "PvP"]]
const PVP_FILE := "user://pvp_tab.cfg"
var _swap_from := -1   # the raider's screen during staging: first slot clicked for a swap
var pvp_items: Array = []   # item ids you Ctrl + left clicked into the PvP tab (kept between games), in tab order
var _pvp_pick := -1         # PvP tab: the first item clicked to swap positions (index in pvp_shown())
var creative: CreativePanel
var _marks: Control
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _craft_cat := "All"
var craft_search: LineEdit
var craft_only := false        # "Craftable only" toggle
var craft_my_weapon := false   # "My weapon only": weapons of the type you hold, no other weapon types
const CRAFT_PINNED := ["workbench", "alchemy_table"]   # the crafting stations, always at the top
const CRAFT_CATS := ["All", "Weapons & Tools", "Armor", "Building", "Traps & Defenses", "Consumables", "Materials"]
var _minimap: TextureRect
var _minimap_tex := AtlasTexture.new()
var _dot: Control                 # the red you-are-here dot (placed every frame)
var _hp_bar: ProgressBar
var _food_bar: ProgressBar
var _fx_row: HFlowContainer   # active potion effects: icon + time left
var _fx_sig := ""
var _xp_bar: ProgressBar
var _clock: Label
var _zone: Label
var _stats: Label
var _msgs: VBoxContainer
var _craft_win: PanelContainer
var _craft_list: VBoxContainer
var _tooltip: Label
var _tip_box: PanelContainer
var _cursor_icon: TextureRect
var _cursor_count: Label
var _death: Label
var _hover_slot := -1
var _craft_sig := ""
var _craft_t := 0.0


func _ready() -> void:
	layer = 10
	_load_pvp_items()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_side_panel()
	_build_messages()
	_build_abilities()
	_build_crafting()

	_death = _label(36)
	_death.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death.position = Vector2(180, 280)
	_death.size = Vector2(600, 100)
	_death.visible = false
	_root.add_child(_death)

	_tip_box = PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.06, 0.06, 0.08, 0.96)
	tsb.border_color = Color(0.55, 0.5, 0.4)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(4)
	tsb.set_content_margin_all(8)
	_tip_box.add_theme_stylebox_override("panel", tsb)
	_tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_box.z_index = 100
	_tooltip = _label(14)
	_tooltip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip.custom_minimum_size = Vector2(320, 0)
	_tip_box.add_child(_tooltip)
	_tip_box.visible = false
	_cursor_icon = TextureRect.new()
	_cursor_icon.size = Vector2(32, 32)
	_cursor_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cursor_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_icon.z_index = 20
	_root.add_child(_cursor_icon)
	_cursor_count = _label(14)
	_cursor_count.position = Vector2(18, 18)
	_cursor_icon.add_child(_cursor_count)

	skills_panel = SkillsPanel.new()
	_root.add_child(skills_panel)
	creative = CreativePanel.new()
	_root.add_child(creative)
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.position = Vector2(-300, 14)
	_boss_box.custom_minimum_size = Vector2(440, 0)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_name = _label(18)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_color_override("font_color", Color(1, 0.75, 0.6))
	_boss_box.add_child(_boss_name)
	_boss_bar = _bar(Color(0.75, 0.12, 0.15))
	_boss_bar.custom_minimum_size = Vector2(440, 18)
	_boss_box.add_child(_boss_bar)
	_boss_box.visible = false
	_root.add_child(_boss_box)
	_root.add_child(_tip_box)
	Game.player.inventory.changed.connect(_refresh_slots)
	_refresh_slots()
	if not Game.skip_class_select:
		add_child.call_deferred(MainMenu.new())


# ---------------------------------------------------------------- building the UI
func _build_side_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -PANEL_W
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.12, 0.11)
	sb.border_color = Color(0.32, 0.29, 0.25)
	sb.border_width_left = 3
	sb.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_panel.add_child(vb)

	_minimap = TextureRect.new()
	_minimap.custom_minimum_size = Vector2(300, 150)
	_minimap.stretch_mode = TextureRect.STRETCH_SCALE
	_minimap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # its size comes from the panel, not the map window
	_minimap.texture = _minimap_tex
	_minimap_tex.atlas = Game.world.minimap_texture
	vb.add_child(_minimap)
	_dot = MinimapDot.new()
	_minimap.add_child(_dot)
	_marks = MinimapMarks.new()
	_marks.hud = self
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.add_child(_marks)

	_clock = _label(14)
	vb.add_child(_clock)
	_zone = _label(16)
	vb.add_child(_zone)
	_xp_bar = _bar(Color(0.55, 0.35, 0.9))
	_xp_bar.custom_minimum_size = Vector2(300, 16)
	vb.add_child(_xp_bar)
	_hp_bar = _bar(Color(0.8, 0.18, 0.2))
	vb.add_child(_hp_bar)
	_food_bar = _bar(Color(0.85, 0.6, 0.2))
	vb.add_child(_food_bar)
	_fx_row = HFlowContainer.new()
	_fx_row.add_theme_constant_override("h_separation", 4)
	_fx_row.custom_minimum_size = Vector2(300, 0)
	vb.add_child(_fx_row)

	vb.add_child(_header("Equipment"))
	var eq := HBoxContainer.new()
	eq.add_theme_constant_override("separation", 6)
	eq.add_child(_new_slot(Player.SLOT_WEAPON, 44))
	eq.add_child(_new_slot(Player.SLOT_ARMOR, 44))
	eq.add_child(_new_slot(Player.SLOT_BOOTS, 44))
	eq.add_child(_new_slot(Player.SLOT_OFFHAND, 44))
	_stats = _label(13)
	_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eq.add_child(_stats)
	vb.add_child(eq)
	var eq2 := HBoxContainer.new()
	eq2.add_theme_constant_override("separation", 6)
	eq2.add_child(_new_slot(Player.SLOT_RING1, 38))
	eq2.add_child(_new_slot(Player.SLOT_RING2, 38))
	eq2.add_child(_new_slot(Player.SLOT_AMULET, 38))
	eq2.add_child(_new_slot(Player.SLOT_AMMO, 38))
	var rl := _label(11)
	rl.text = "rings · amulet\n· arrows"
	rl.modulate = Color(1, 1, 1, 0.6)
	eq2.add_child(rl)
	vb.add_child(eq2)

	vb.add_child(_header("Backpack   (right click: use / equip / place, Ctrl + left click: PvP tab)"))
	var cats := HFlowContainer.new()
	cats.add_theme_constant_override("h_separation", 3)
	cats.add_theme_constant_override("v_separation", 3)
	for c in BAG_CATS:
		var cb := Button.new()
		cb.text = c[1]
		cb.tooltip_text = c[0]
		cb.toggle_mode = true
		cb.button_pressed = c[0] == _bag_cat
		cb.add_theme_font_size_override("font_size", 11)
		if c[0] == "PvP":
			cb.tooltip_text = "PvP"
			cb.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
		cb.pressed.connect(func():
			_bag_cat = c[0]
			_pvp_pick = -1
			for other in cats.get_children():
				other.button_pressed = other.tooltip_text == c[0]
			if c[0] == "PvP" and pvp_items.is_empty():
				Game.message("Your PvP tab is empty: Ctrl + left click items in your backpack to add them.", Color(1, 0.75, 0.6))
			_refresh_slots())
		cats.add_child(cb)
	vb.add_child(cats)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 250)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 6
	_bag_grid.add_theme_constant_override("h_separation", 6)
	_bag_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_bag_grid)
	vb.add_child(scroll)

	var b := Button.new()
	b.text = "Crafting  [B]"
	b.pressed.connect(toggle_crafting)
	vb.add_child(b)


func _build_abilities() -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hb.position = Vector2(16, -BOTTOM_H + 4)
	_root.add_child(hb)
	for i in 4:
		var a := AbilitySlot.new()
		a.index = i
		a.key = ["Q", "W", "E", "R"][i]
		hb.add_child(a)


func _build_messages() -> void:
	_msgs = VBoxContainer.new()
	_msgs.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	# pinned by its BOTTOM edge, a gap above the skill bar; extra lines grow upward, never into the bar
	_msgs.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_msgs.offset_left = 14
	_msgs.offset_right = 614
	_msgs.offset_bottom = -BOTTOM_H - 26
	_msgs.offset_top = _msgs.offset_bottom - 130
	_msgs.alignment = BoxContainer.ALIGNMENT_END
	_msgs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_msgs)


func _build_crafting() -> void:
	_craft_win = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.08, 0.95)
	sb.border_color = Color(0.4, 0.35, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(8)
	_craft_win.add_theme_stylebox_override("panel", sb)
	_craft_win.position = Vector2(150, 70)
	_craft_win.custom_minimum_size = Vector2(660, 0)
	var vb := VBoxContainer.new()
	var top := HBoxContainer.new()
	var title := _label(18)
	title.text = "Crafting  (carry a station in your backpack, or stand near one)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close := Button.new()
	close.text = " X "
	close.pressed.connect(toggle_crafting)
	top.add_child(close)
	vb.add_child(top)
	var cats := HBoxContainer.new()
	for c in CRAFT_CATS:
		var cb := Button.new()
		cb.text = c
		cb.toggle_mode = true
		cb.button_pressed = c == _craft_cat
		cb.pressed.connect(func():
			_craft_cat = c
			for other in cats.get_children():
				other.button_pressed = other.text == c
			_craft_sig = ""
			_craft_t = 0.0)
		cats.add_child(cb)
	vb.add_child(cats)
	var srow := HBoxContainer.new()
	craft_search = LineEdit.new()
	craft_search.placeholder_text = "Search: name, weapon type (claws, rifle...), slot (boots, ring...) or ingredient"
	craft_search.clear_button_enabled = true
	craft_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_search.text_changed.connect(func(_t):
		_craft_sig = ""
		_craft_t = 0.0)
	craft_search.text_submitted.connect(func(_t): craft_search.release_focus())
	srow.add_child(craft_search)
	var only := CheckBox.new()
	only.text = "Craftable only"
	only.toggled.connect(func(on):
		craft_only = on
		_craft_sig = ""
		_craft_t = 0.0)
	srow.add_child(only)
	var mine := CheckBox.new()
	mine.text = "My weapon only"
	mine.tooltip_text = "Only weapons of the type you have equipped (a shotgun: only shotguns). Armor, tools and everything else still show."
	mine.toggled.connect(func(on):
		craft_my_weapon = on
		_craft_sig = ""
		_craft_t = 0.0)
	srow.add_child(mine)
	vb.add_child(srow)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(644, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_craft_list = VBoxContainer.new()
	_craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_craft_list)
	vb.add_child(scroll)
	_craft_win.add_child(vb)
	_craft_win.visible = false
	_root.add_child(_craft_win)


func _label(size: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	return l


func _header(t: String) -> Label:
	var l := _label(13)
	l.text = t
	l.modulate = Color(0.85, 0.78, 0.6)
	return l


func _update_effects(p: Player) -> void:
	## One small icon per active potion effect, with the time left under it (hover: what it does).
	var fx := p.active_effects()
	var sig := ""
	for e in fx:
		sig += "%s|%d;" % [e[1], ceili(absf(float(e[2])))]
	if sig == _fx_sig:
		return
	_fx_sig = sig
	for c in _fx_row.get_children():
		c.queue_free()
	for e in fx:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.tooltip_text = String(e[1])
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		var icon_id := String(e[0])
		var is_ult := icon_id.begins_with("skill:")
		var ic := TextureRect.new()
		ic.texture = _skill_tex(icon_id.substr(6)) if is_ult else Items.icon(icon_id)
		if ic.texture == null:
			ic.texture = Items.icon("gem")
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)
		var l := _label(11)
		var t := float(e[2])
		l.text = ("x%d" % int(-t)) if t < 0.0 else (("%dm" % ceili(t / 60.0)) if t >= 90.0 else ("%ds" % ceili(t)))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if is_ult:   # running ultimates: gold time, turning red for the last 3s
			l.modulate = Color(1, 0.55, 0.45) if t < 3.0 else Color(1, 0.85, 0.35)
			box.tooltip_text = "ULTIMATE  " + box.tooltip_text
		else:
			l.modulate = Color(1, 0.6, 0.5) if t >= 0.0 and t < 10.0 else Color(0.9, 0.95, 1)
		box.add_child(l)
		_fx_row.add_child(box)


var _skill_texs := {}


func _skill_tex(id: String) -> Texture2D:
	if not _skill_texs.has(id):
		var path := "res://assets/skills/%s.png" % id
		_skill_texs[id] = load(path) if ResourceLoader.exists(path) else null
	return _skill_texs[id]


func _bar(col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 20)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.05)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	var l := _label(13)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.name = "Text"
	b.add_child(l)
	return b


func _new_slot(i: int, size: int) -> SlotUI:
	var s := SlotUI.new()
	s.index = i
	s.custom_minimum_size = Vector2(size, size)
	s.clicked.connect(_on_slot_clicked)
	s.hovered.connect(func(idx): _hover_slot = idx)
	_slots.append(s)
	return s


# ---------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	var p := Game.player
	_hp_bar.max_value = p.max_hp
	_hp_bar.value = p.hp
	_hp_bar.get_node("Text").text = "Health  %d / %d" % [ceili(p.hp), int(p.max_hp)]
	_xp_bar.max_value = Player.xp_to_next(p.level)
	_xp_bar.value = p.xp
	_xp_bar.get_node("Text").text = "Level %d    %d / %d xp" % [p.level, p.xp, Player.xp_to_next(p.level)]
	_update_effects(p)
	_food_bar.max_value = Player.MAX_FOOD
	_food_bar.value = p.food
	_food_bar.get_node("Text").text = "Food  %d:%02d" % [int(p.food) / 60, int(p.food) % 60] if p.food > 0 else "Starving!"
	_clock.text = "%s%s     x %d  y %d" % [Game.clock_text(), "  (night)" if Game.is_night() else "", p.cell().x, p.cell().y]
	var pc := p.cell()
	var bio := Defs.biome(Game.world.get_biome(pc))
	var lvl := Game.world.level_at(pc)
	_zone.text = "%s   ·   Danger level %d" % [bio.name, lvl]
	_zone.modulate = Color(0.6, 1, 0.6) if lvl < 25 else (Color(1, 0.9, 0.4) if lvl < 50 else (Color(1, 0.6, 0.3) if lvl < 70 else Color(1, 0.35, 0.3)))
	_stats.text = "Atk %d  Def %d\nDodge %d%% Spd %+d%%" % [int(p.attack_damage()), int(p.defense()), int(p.dodge_chance() * 100), int(p.speed_bonus() * 100)]
	if p.kit is MageKit:
		var mk := p.kit as MageKit
		if mk.undead_alive() > 0 or p.has_milestone("soul_harvest"):
			_stats.text += "\nSouls %d / %d  Undead %d" % [mk.souls, mk.raise_cost(), mk.undead_alive()]
	var bb: Dictionary = Game.dungeons.boss_bar() if Game.dungeons else {}
	_boss_box.visible = not bb.is_empty()
	if not bb.is_empty():
		_boss_name.text = "%s   (level %d)%s" % [bb.name, int(bb.level), "   — phase %d" % (int(bb.phase) + 1) if int(bb.phase) > 0 else ""]
		_boss_bar.max_value = bb.max
		_boss_bar.value = bb.hp
		_boss_bar.get_node("Text").text = "%d / %d" % [ceili(bb.hp), int(bb.max)]

	_update_minimap(p)


	var mouse := _root.get_local_mouse_position()
	var tip := ""
	if _hover_slot >= 0 and p.inventory.slots[_hover_slot] != null and cursor_item == null:
		tip = Items.describe(p.inventory.slots[_hover_slot]["id"])
	else:
		var hc := get_viewport().gui_get_hovered_control()
		if hc != null and hc.tooltip_text != "":
			tip = hc.tooltip_text
	_tip_box.visible = tip != ""
	if tip != "":
		if _tooltip.text != tip:
			_tooltip.text = tip
			_tip_box.reset_size()
		var vs := get_viewport().get_visible_rect().size
		var pos := mouse + Vector2(18, 16)
		var sz := _tip_box.size
		if pos.x + sz.x > vs.x:
			pos.x = mouse.x - sz.x - 12
		if pos.y + sz.y > vs.y:
			pos.y = mouse.y - sz.y - 12
		_tip_box.position = pos

	_cursor_icon.visible = cursor_item != null
	if cursor_item != null:
		_cursor_icon.texture = Items.icon(cursor_item["id"])
		_cursor_icon.position = mouse + Vector2(4, 4)
		_cursor_count.text = str(cursor_item["count"]) if cursor_item["count"] > 1 else ""

	_death.visible = p.dead
	if p.dead:
		_death.text = "You are dead\nrespawning in %d" % ceili(p._respawn_t)
		if ArenaMode.current != null:
			_death.text = "You are dead\nthe next round is coming"
		elif RaidMode.current != null and RaidMode.current.phase == "raid":
			_death.text = "You are dead\nback at your camp in %d   (%d %s left)" % [ceili(p._respawn_t), RaidMode.current.lives, "life" if RaidMode.current.lives == 1 else "lives"]
		elif Game.in_match() and Game.match_mgr.is_host and Game.match_mgr.phase == "raid":
			_death.text = "You are dead\nrespawning %s in %d\n(C: respawn %s instead)" % ["at your core" if Game.match_mgr.respawn_at_core else "outside your base",
				ceili(p._respawn_t), "outside your base" if Game.match_mgr.respawn_at_core else "at your core"]

	if _craft_win.visible:
		_craft_t -= delta
		if _craft_t <= 0.0:
			_craft_t = 0.3
			_rebuild_crafting()


func message(text: String, col: Color) -> void:
	var l := _label(15)
	l.text = text
	l.modulate = col
	_msgs.add_child(l)
	while _msgs.get_child_count() > 5:
		var old := _msgs.get_child(0)
		_msgs.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)


func mouse_over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null


func _refresh_slots() -> void:
	var inv := Game.player.inventory
	var idx := inv.bag_indices()
	if _bag_cat != "All":   # filtered: only the matching items, no empty slots
		var all_idx := idx
		if _bag_cat == "PvP":   # your own pick of items for the fight: one tile each, its position = its hotkey
			idx = []
			for n in pvp_shown().size():
				idx.append(pvp_slot_of(n))
		else:
			idx = idx.filter(func(i): return inv.slots[i] != null and craft_category(inv.slots[i]["id"]) == _bag_cat)
			var empties := all_idx.filter(func(i): return inv.slots[i] == null)
			idx.append_array(empties.slice(0, 5))   # somewhere to put things down
	if idx != _bag_shown:  # contents / filter changed: rebuild the grid
		_bag_shown = idx
		for c in _bag_grid.get_children():
			_slots.erase(c)
			c.queue_free()
		for i in idx:
			_bag_grid.add_child(_new_slot(i, 44))
	var picked := pvp_slot_of(_pvp_pick) if _bag_cat == "PvP" and _pvp_pick >= 0 else -2
	for s in _slots:
		s.set_item(inv.slots[s.index], s.index == Game.player.selected or s.index == picked)
	_craft_t = 0.0


func _input(event: InputEvent) -> void:
	## Hotkeys are read before the menus see them (Tab would otherwise just move button focus),
	## except while typing in a text box.
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		if event.keycode == KEY_ESCAPE:   # stop typing, back to the game keys
			focus.release_focus()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("skills"):
		skills_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("crafting"):
		toggle_crafting()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_potion") and Game.player and not Game.player.dead:
		Game.player.quick_potion()
	elif event.is_action_pressed("all_potions") and Game.player and not Game.player.dead:
		Game.player.drink_all_potions()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9 and Game.player and not Game.player.dead:
		if pvp_hotkey(event.physical_keycode - KEY_1):
			get_viewport().set_input_as_handled()


func pvp_shown() -> Array:
	## The PvP tab as you see it: your PvP items that you have, in tab order. Tile n = hotkey n+1.
	var inv := Game.player.inventory
	return pvp_items.filter(func(id): return inv.count_of(String(id)) > 0)


func pvp_number(id: String) -> int:
	## The hotkey (1-9) an item has right now, 0 if none.
	var n := pvp_shown().find(id)
	return n + 1 if n >= 0 and n < 9 else 0


func pvp_slot_of(n: int) -> int:
	## The backpack slot hotkey n+1 uses: the first stack of the n-th tile of your PvP tab (-1: none).
	var shown := pvp_shown()
	if n < 0 or n >= shown.size():
		return -1
	var inv := Game.player.inventory
	for i in inv.bag_indices():
		if inv.slots[i] != null and String(inv.slots[i]["id"]) == String(shown[n]):
			return i
	return -1


func pvp_swap(a: int, b: int) -> void:
	## Swap two tiles of the PvP tab: their positions and so their hotkeys (your backpack doesn't move).
	var shown := pvp_shown()
	if a < 0 or b < 0 or a >= shown.size() or b >= shown.size() or a == b:
		return
	var ia := pvp_items.find(shown[a])
	var ib := pvp_items.find(shown[b])
	var t = pvp_items[ia]
	pvp_items[ia] = pvp_items[ib]
	pvp_items[ib] = t
	_save_pvp_items()
	_bag_shown = []
	_refresh_slots()


func pvp_hotkey(n: int) -> bool:
	## 1-9: use the PvP tab's items in order: drink / eat it, equip it, or select it to throw / place.
	var i := pvp_slot_of(n)
	if i < 0:
		return false
	var d := Items.get_def(Game.player.inventory.slots[i]["id"])
	if d.has("place") or d.has("floor") or d.has("throw") or d.has("gear") or d.has("food") or d.has("heal") or d.has("buff") or d.has("use"):
		Game.player.select_item(i)
	else:
		Game.player.use_slot(i)   # potions, elixirs, weapons, armor...
	_refresh_slots()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel") and skills_panel.visible:
		skills_panel.visible = false
		return
	if event.is_action_pressed("cancel") and _craft_win.visible:
		toggle_crafting()
	elif cursor_item != null and event is InputEventMouseButton and event.pressed:
		_drop_cursor_item()
		get_viewport().set_input_as_handled()


func _focus_search() -> void:
	if _craft_win.visible:   # it may have been closed again in the same frame
		craft_search.grab_focus()


func toggle_crafting() -> void:
	_craft_win.visible = not _craft_win.visible
	if not _craft_win.visible and craft_search:
		craft_search.release_focus()
	elif craft_search:   # open: type right away to search (Esc closes)
		_focus_search.call_deferred()
	_craft_sig = ""
	_craft_t = 0.0


func _drop_cursor_item() -> void:
	Game.world.spawn_drop(Game.player.cell(), cursor_item["id"], cursor_item["count"])
	Game.message("Dropped %d %s." % [cursor_item["count"], Items.name_of(cursor_item["id"])])
	cursor_item = null


# ---------------------------------------------------------------- slot clicks
func _accepts(slot: int, id: String) -> bool:
	if slot == Player.SLOT_WEAPON:
		return Items.get_def(id).has("weapon")
	if slot == Player.SLOT_ARMOR:
		return Items.get_def(id).has("armor")
	if slot == Player.SLOT_BOOTS:
		return Items.get_def(id).has("boots")
	if slot == Player.SLOT_RING1 or slot == Player.SLOT_RING2:
		return Items.get_def(id).has("ring")
	if slot == Player.SLOT_AMULET:
		return Items.get_def(id).has("amulet")
	if slot == Player.SLOT_AMMO:
		return Items.get_def(id).has("ammo")
	if slot == Player.SLOT_OFFHAND:
		var p := Game.player
		var od := Items.get_def(id)
		return (od.has("shield") or od.has("quiver") or od.has("tome")) and not p.weapon_def().get("two_handed", false)
	if slot == Player.SLOT_WEAPON:
		return Items.get_def(id).has("weapon") and not (Items.get_def(id).get("two_handed", false) and Game.player.inventory.slots[Player.SLOT_OFFHAND] != null)
	return true


func toggle_pvp_item(id: String) -> void:
	if id in pvp_items:
		pvp_items.erase(id)
		Game.message("%s removed from your PvP tab." % Items.name_of(id), Color(0.85, 0.85, 0.9))
	else:
		pvp_items.append(id)
		Game.message("%s added to your PvP tab." % Items.name_of(id), Color(1, 0.75, 0.6))
	_save_pvp_items()
	_bag_shown = []
	_refresh_slots()


func _save_pvp_items() -> void:
	var cf := ConfigFile.new()
	cf.set_value("pvp", "items", pvp_items)
	cf.save(PVP_FILE)


func _load_pvp_items() -> void:
	var cf := ConfigFile.new()
	if cf.load(PVP_FILE) == OK:
		pvp_items = Array(cf.get_value("pvp", "items", []))


func _on_slot_clicked(i: int, button: int) -> void:
	var p := Game.player
	var inv := p.inventory
	var s = inv.slots[i]
	if button == MOUSE_BUTTON_RIGHT:
		if cursor_item == null and s != null:
			var d := Items.get_def(s["id"])
			if d.has("place") or d.has("floor"):
				p.select_item(i)  # building / trap: select it, then left click the ground
			else:
				p.use_slot(i)  # eat / drink / equip
			_refresh_slots()
		return
	# Ctrl + left click: add to / remove from the PvP tab
	if Input.is_key_pressed(KEY_CTRL) and s != null and cursor_item == null:
		toggle_pvp_item(String(s["id"]))
		return
	# in the PvP tab, left click two items to swap their positions (= their hotkeys)
	if _bag_cat == "PvP" and s != null and cursor_item == null:
		var n := pvp_shown().find(String(s["id"]))
		if _pvp_pick < 0 or _pvp_pick == n:
			_pvp_pick = -1 if _pvp_pick == n else n
			if _pvp_pick >= 0:
				Game.message("Now left click the PvP item to swap places (and hotkeys) with.", Color(0.9, 0.85, 0.7))
		else:
			pvp_swap(_pvp_pick, n)
			_pvp_pick = -1
		_refresh_slots()
		return
	# left click: pick up / put down / swap / merge
	if p.net_proxy:   # the raider's screen mirrors the host: moving items goes through it
		if Game.match_mgr and Game.match_mgr.phase in ["prep", "staging"] and i < Player.BAG:
			if _swap_from < 0 or _swap_from == i:
				_swap_from = -1 if _swap_from == i else i
				if _swap_from >= 0:
					Game.message("Now left click the slot to swap it with.", Color(0.9, 0.85, 0.7))
			else:
				p.swap_slots(_swap_from, i)
				_swap_from = -1
			return
		Game.message("During the raid: right click items to use / equip them (rearrange them during staging).", Color(0.9, 0.85, 0.7))
		return
	if cursor_item == null:
		cursor_item = s
		inv.slots[i] = null
	elif not _accepts(i, cursor_item["id"]):
		Game.message("That doesn't go there.", Color(1, 0.7, 0.5))
		return
	elif s == null:
		inv.slots[i] = cursor_item
		cursor_item = null
	elif s["id"] == cursor_item["id"]:
		var mv: int = mini(Items.max_stack(s["id"]) - s["count"], cursor_item["count"])
		s["count"] += mv
		cursor_item["count"] -= mv
		if cursor_item["count"] <= 0:
			cursor_item = null
	else:
		inv.slots[i] = cursor_item
		cursor_item = s
	inv.changed.emit()


# ---------------------------------------------------------------- crafting
func recipe_state(r: Dictionary, who: Player = null) -> int:
	## 0 = craftable, 1 = station ok but missing items, 2 = needs a station nearby, 3 = another class's gear
	var p := who if who != null else Game.player
	if not recipe_for_class(r, p):
		return 3
	if r.has("requires") and not p.has_milestone(String(r.requires)):
		return 2
	if Game.cheats.get("free_craft", false):
		return 0
	var station: String = r.get("station", "")
	if station != "" and not p.has_station(station):
		return 2
	return 0 if p.inventory.has_all(r.ingredients) else 1


static func recipe_for_class(r: Dictionary, p: Player) -> bool:
	## You only see (and can craft) the weapons and gear of your own class, and only items of the world you're in:
	## the result AND every ingredient (a medieval recipe for a shared item, like the Siege Bomb's, stays hidden
	## in the sci-fi world, which has its own).
	if Game.world != null:
		if not Items.in_world(String(r.result), Game.world.kind):
			return false
		for k in r.ingredients:
			if not obtainable(String(k), Game.world.kind):
				return false
	var owner := Items.class_owner(String(r.result))
	return owner == "" or owner == p.char_class


static func craft_category(id: String) -> String:
	var d := Items.get_def(id)
	if d.has("weapon") or d.has("tool") or d.has("gear") or d.has("quiver") or d.has("tome") or d.get("charm", "") != "":
		return "Weapons & Tools"
	if d.has("armor") or d.has("shield") or d.has("boots") or d.has("ring") or d.has("amulet"):
		return "Armor"
	if d.has("place"):
		var od := Defs.obj(Defs.object_id(String(d.place)))
		return "Traps & Defenses" if od.has("trap") or od.has("lure") or od.has("thorns") or od.has("defense") else "Building"
	if d.has("floor"):
		return "Building"
	if d.has("food") or d.has("heal") or d.has("potion") or d.has("elixir") or d.has("throw") or d.has("use") or d.has("buff") or d.has("merc"):
		return "Consumables"
	return "Materials"


static var _scifi_mats := {}


static func obtainable(id: String, world_kind: String) -> bool:
	## Can you get this item in this world? Medieval: anything not sci-fi. Sci-fi: sci-fi items, plus the
	## shared materials the sci-fi world actually gives (its objects, creatures, loot, and what's craftable from
	## those) — so ant powder, coal or hide (shared, but medieval-only in practice) don't count there.
	if not Items.in_world(id, world_kind):
		return false
	if world_kind != "scifi" or Items.world_of(id) == "scifi":
		return true
	if _scifi_mats.is_empty():
		var got := {}
		var objs: Array = [Defs.O_ROCK, Defs.O_IRON_ROCK, Defs.O_COPPER_ROCK, Defs.O_DEAD_TREE]
		for o in range(Defs.O_SCRAP_PILE, Defs.OBJECT_COUNT + 1):
			objs.append(o)
		for o in objs:
			for d in Defs.obj(o).get("harvest", {}).get("drops", []):
				got[String(d[0])] = true
		for k in Monsters.MONSTERS:
			if Monsters.world_of(k) == "scifi":
				for d in Monsters.MONSTERS[k].get("drops", []):
					got[String(d[0])] = true
		for t in World.SCIFI_LOOT:
			for e in World.SCIFI_LOOT[t]:
				got[String(e[0])] = true
		for again in 4:   # and whatever you can craft from those
			for r in Items.recipes:
				if got.has(String(r.result)) or Items.world_of(String(r.result)) == "medieval":
					continue
				var ok := true
				for k in r.ingredients:
					if not got.has(String(k)) and Items.world_of(String(k)) != "scifi":
						ok = false
						break
				if ok:
					got[String(r.result)] = true
		_scifi_mats = got
	return _scifi_mats.has(id)


static func craft_group(id: String) -> String:
	## The heading a recipe is listed under: the weapon type for weapons ("Bio-Claws"), the slot for gear.
	if id in CRAFT_PINNED:
		return "Crafting stations"
	var d := Items.get_def(id)
	var cls := String(d.get("class", ""))
	if cls != "" and Skills.CLASS_NAMES.has(cls):
		return String(Skills.CLASS_NAMES[cls])
	if d.has("tool"):
		return "Tools"
	for k in [["armor", "Body armor"], ["boots", "Boots"], ["ring", "Rings"], ["amulet", "Amulets"], ["shield", "Off-hand"]]:
		if d.has(k[0]):
			return k[1]
	return craft_category(id)


static func craft_strength(id: String) -> float:
	## How strong a piece of gear is, to list the weakest first and the best last:
	## weapons by damage per second, armor by armor (+ a bit for health).
	var d := Items.get_def(id)
	if d.get("weapon", false):
		return float(d.get("damage", 0)) / maxf(0.1, float(d.get("attack_speed", 1.0)))
	return float(d.get("armor", 0)) + float(d.get("max_hp", 0)) * 0.2 + float(d.get("dmg_pct", 0)) * 50.0


static func craft_stats(id: String) -> String:
	var d := Items.get_def(id)
	if d.get("weapon", false):
		return "%d dmg / %.2fs" % [int(d.get("damage", 0)), float(d.get("attack_speed", 1.0))]
	var bits: Array[String] = []
	if d.has("armor"):
		bits.append("+%d armor" % int(d.armor))
	if d.has("max_hp"):
		bits.append("+%d health" % int(d.max_hp))
	return ", ".join(bits)


func _rebuild_crafting() -> void:
	var entries := []
	var q := craft_search.text.strip_edges().to_lower() if craft_search else ""
	var held := Game.player.weapon_class()
	var sig := _craft_cat + Game.player.char_class + "|" + q + str(craft_only) + str(craft_my_weapon) + held
	for r in Items.recipes:
		if craft_my_weapon and not weapon_filter_ok(String(r.result), held):
			continue
		if q != "":   # searching looks through every category
			if not recipe_matches(r, q):
				continue
		elif _craft_cat != "All" and craft_category(r.result) != _craft_cat:
			continue
		var st := recipe_state(r)
		if st == 3 or (craft_only and st != 0):
			continue
		entries.append([st, r])
		sig += str(st)
		if st == 1:   # keep "what's missing" up to date as you gather
			for k in r.ingredients:
				sig += str(mini(Game.player.inventory.count_of(k), int(r.ingredients[k])))
	if sig == _craft_sig:
		return
	_craft_sig = sig
	for c in _craft_list.get_children():
		c.queue_free()
	# grouped (weapon type / slot / category), and inside a group from weakest to strongest
	var cat_order := CRAFT_CATS
	entries.sort_custom(func(a, b):
		var ra: String = a[1].result
		var rb: String = b[1].result
		var pa := ra in CRAFT_PINNED
		var pb := rb in CRAFT_PINNED
		if pa != pb:   # the stations first, whatever the sort
			return pa
		if pa and pb:
			return CRAFT_PINNED.find(ra) < CRAFT_PINNED.find(rb)
		var ca := cat_order.find(craft_category(ra))
		var cb := cat_order.find(craft_category(rb))
		if ca != cb:
			return ca < cb
		var ga := craft_group(ra)
		var gb := craft_group(rb)
		if ga != gb:
			return ga < gb
		var sa := craft_strength(ra)
		var sb := craft_strength(rb)
		if not is_equal_approx(sa, sb):
			return sa < sb
		return Items.name_of(ra) < Items.name_of(rb))
	var last_group := ""
	if entries.is_empty():
		var none := _label(14)
		none.text = "  Nothing here." + ("  (Craftable only is on.)" if craft_only else "")
		_craft_list.add_child(none)
	for e in entries:
		var st: int = e[0]
		var r: Dictionary = e[1]
		var grp := craft_group(String(r.result))
		if grp != last_group:
			last_group = grp
			var h := _label(14)
			h.text = grp
			h.modulate = Color(1, 0.85, 0.5)
			_craft_list.add_child(h)
		var parts: Array[String] = []
		for k in r.ingredients:
			parts.append("%d %s" % [int(r.ingredients[k]), Items.name_of(k)])
		var stats := craft_stats(String(r.result))
		var txt := "%s x%d%s   ←   %s" % [Items.name_of(r.result), int(r.count), ("   [%s]" % stats) if stats != "" else "", ", ".join(parts)]
		if st == 2:
			txt += "   [near %s]" % Items.name_of(r.station)
		var b := Button.new()
		b.text = txt
		b.icon = Items.icon(r.result)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 38)
		b.disabled = st != 0
		var need := recipe_missing(r)
		b.tooltip_text = Items.describe(r.result) + ("\n\n" + need if need != "" else "\n\nYou can craft this now.")
		b.pressed.connect(craft.bind(r))
		_craft_list.add_child(b)


static func weapon_filter_ok(id: String, held: String) -> bool:
	## "My weapon only": weapons of another type are hidden; gathering tools (axes / pickaxes everyone
	## uses), armor and the rest stay. Knight battle axes are weapons too, so they follow the filter.
	var d := Items.get_def(id)
	if not d.get("weapon", false) or id in Items.SHARED_TOOLS or (d.has("tool") and String(d.get("class", "")) == ""):
		return true
	return String(d.get("class", "")) == held


static func recipe_matches(r: Dictionary, q: String) -> bool:
	## Crafting search: the item's name, its weapon type (name or id: "claw" finds every Bio-Claws weapon,
	## even Chitin Rippers), its slot / heading ("boots", "rings", "tools"), or any ingredient's name.
	if Items.name_of(String(r.result)).to_lower().contains(q) or String(r.result).contains(q):
		return true
	var d := Items.get_def(String(r.result))
	var cls := String(d.get("class", ""))
	if cls != "" and (cls.contains(q) or String(Skills.CLASS_NAMES.get(cls, "")).to_lower().contains(q)):
		return true
	if craft_group(String(r.result)).to_lower().contains(q):
		return true
	for k in r.ingredients:
		if Items.name_of(String(k)).to_lower().contains(q):
			return true
	return false


func recipe_missing(r: Dictionary) -> String:
	## What you still need for a recipe, for its tooltip.
	var p := Game.player
	var lines: Array[String] = []
	if r.has("requires") and not p.has_milestone(String(r.requires)):
		lines.append("Needs the %s passive (Trickster)." % String(r.requires).replace("_", " ").capitalize())
	var station: String = r.get("station", "")
	if station != "" and not p.has_station(station):
		lines.append("Needs a %s: carry one in your backpack or stand near one." % Items.name_of(station).to_lower())
	for k in r.ingredients:
		var have := p.inventory.count_of(k)
		var want := int(r.ingredients[k])
		if have < want:
			lines.append("  %d more %s  (you have %d / %d)" % [want - have, Items.name_of(k), have, want])
	if lines.is_empty():
		return ""
	return "Missing:\n" + "\n".join(lines)


func craft(r: Dictionary, who: Player = null) -> bool:
	var pl := who if who != null else Game.player
	if pl.net_proxy and Game.net:   # raider's screen: the host crafts for us
		Game.net.send_input("craft_recipe", [Items.recipes.find(r)])
		return true
	if recipe_state(r, pl) != 0:
		return false
	var inv := pl.inventory
	if not Game.cheats.get("free_craft", false):
		for k in r.ingredients:
			inv.remove(k, int(r.ingredients[k]))
	var n := int(r.count)
	if Items.get_def(r.result).get("ammo", false) and pl.skills_owned.has("qv_bundle"):
		n = int(ceil(n * 1.5))
	var left := inv.add(r.result, n)
	if left > 0:
		Game.world.spawn_drop(pl.cell(), r.result, left)
	pl.msg("Crafted %s." % Items.name_of(r.result), Color(0.8, 1, 0.8))
	_craft_sig = ""
	_craft_t = 0.0
	return true


func minimap_region(focus: Vector2, view: Vector2, map: Vector2) -> Rect2:
	## The minimap's window onto the map (in tiles): centred on focus, the size of the minimap control
	## at MINIMAP_ZOOM, and kept inside the map (the dot moves toward the edge instead of the map sliding).
	var sz := view / MINIMAP_ZOOM
	var pos := focus - sz / 2.0
	pos.x = clampf(pos.x, 0.0, maxf(0.0, map.x - sz.x))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, map.y - sz.y))
	return Rect2(pos, sz)


func _update_minimap(p: Player) -> void:
	var view := _minimap.size if _minimap.size.x > 1.0 else Vector2(300, 150)
	var focus := p.position / World.TS
	var img := Game.world.minimap_image
	var reg := minimap_region(focus, view, Vector2(img.get_width(), img.get_height()))
	_minimap_tex.region = reg
	_dot.position = (focus - reg.position) * (view.x / reg.size.x)
	_marks.queue_redraw()


class MinimapMarks extends Control:
	## Dungeon entrances on the minimap (purple diamonds); if none is in view, an arrow at the edge
	## points to the nearest one.
	var hud: Hud

	func _draw() -> void:
		var w := Game.world
		var p := Game.player
		if w == null or p == null or w.is_cave(p.cell()):
			return
		var reg: Rect2 = hud._minimap_tex.region
		var k := size.x / reg.size.x
		var nearest := Vector2.INF
		var nd := 1e12
		var any_in_view := false
		for dg in w.layout.dungeons:
			var e := Vector2(dg.entrance) + Vector2(0.5, 0.5)
			var d := e.distance_squared_to(Vector2(p.cell()))
			var done: bool = Game.dungeons != null and Game.dungeons.is_cleared(dg)
			if d < nd and not done:   # the arrow points to the nearest dungeon you haven't cleared
				nd = d
				nearest = e
			if reg.has_point(e):
				if not done:
					any_in_view = true
				var at := (e - reg.position) * k
				var col := Color(0.45, 0.45, 0.5) if done else (Color(0.8, 0.45, 1.0) if p.level >= Dungeons.MIN_LEVEL else Color(0.6, 0.55, 0.65))
				var pts := PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)])
				draw_colored_polygon(pts, col)
				pts.append(at + Vector2(0, -5))
				draw_polyline(pts, Color.BLACK, 1.0)
		if not any_in_view and nearest != Vector2.INF:
			var c: Vector2 = hud._dot.position   # from where you are (not always the middle, near the map's edges)
			var dir := (nearest - Vector2(p.cell())).normalized()
			# run the arrow out to the minimap's edge
			var tx := ((size.x - 8.0 - c.x) if dir.x > 0.0 else (8.0 - c.x)) / (dir.x if absf(dir.x) > 0.001 else 0.001)
			var ty := ((size.y - 8.0 - c.y) if dir.y > 0.0 else (8.0 - c.y)) / (dir.y if absf(dir.y) > 0.001 else 0.001)
			var t := maxf(0.0, minf(absf(tx), absf(ty)))
			var tip := c + dir * t
			var side := dir.orthogonal() * 7.0
			var arrow := PackedVector2Array([tip, tip - dir * 14.0 + side, tip - dir * 14.0 - side])
			draw_colored_polygon(arrow, Color(0.85, 0.5, 1.0))
			arrow.append(tip)
			draw_polyline(arrow, Color.BLACK, 1.5)
			var f := ThemeDB.fallback_font
			var label := "dungeon %dm" % int(sqrt(nd))
			var lp := tip - dir * 28.0 - Vector2(30, -4)
			lp = lp.clamp(Vector2(2, 12), size - Vector2(70, 4))
			draw_string_outline(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
			draw_string(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.92, 0.78, 1.0))


class MinimapDot extends Control:
	func _draw() -> void:
		draw_rect(Rect2(-2, -2, 4, 4), Color.WHITE)
		draw_rect(Rect2(-1, -1, 2, 2), Color(1, 0.2, 0.2))


class AbilitySlot extends Control:
	## Q/W/E/R: skill icon, key, cooldown sweep; greyed out without the right weapon.
	var index := 0
	var key := "Q"
	var _icon: Texture2D = null   # loaded outside _draw (loading inside draw renders blank)
	var _icon_id := ""

	func _init() -> void:
		custom_minimum_size = Vector2(48, 48)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(_d: float) -> void:
		var p := Game.player
		var want: String = p.current_ultimate().get("id", "") if index == 3 else p.loadout[index]
		if want != _icon_id:
			_icon_id = want
			_icon = null
			if want != "":
				var path := "res://assets/skills/%s.png" % want
				if index != 3:
					_icon = SkillsPanel.skill_icon(want)
				elif ResourceLoader.exists(path):
					_icon = load(path)
		if index == 3:
			var u: Dictionary = p.current_ultimate()
			if u.is_empty():
				tooltip_text = "No ultimate yet — 15 points in one of your sub-classes (Tab) gives a mini version, 25 the real one."
			elif u.get("passive", false) or u.get("choose", false):
				tooltip_text = "%s  [R]  ULTIMATE (%s)\n%s" % [u.name, Orders.ORDERS[u.order].name, u.desc]
			else:
				tooltip_text = "%s  [R]  ULTIMATE (%s)\n%s\nCooldown %ss" % [u.name, Orders.ORDERS[u.order].name, u.desc, str(u.cd)]
			queue_redraw()
			return
		var id: String = p.loadout[index]
		if id == "":
			tooltip_text = "Empty — press Tab to put a skill here."
		else:
			var d: Dictionary = Skills.DEFS[id]
			tooltip_text = "%s  [%s]  (%s)\n%s\nCooldown %ss" % [d.name, key, Skills.CLASS_NAMES[d.class], d.desc, str(d.cd)]
		queue_redraw()

	func _draw() -> void:
		var p := Game.player
		var id: String = p.loadout[index]
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.05, 0.07, 0.9))
		var f := get_theme_default_font()
		if index == 3:
			var u: Dictionary = p.current_ultimate()
			if not u.is_empty():
				var tex: Texture2D = _icon
				var ok: bool = not p.dead
				if tex:
					draw_texture_rect(tex, r.grow(-4), false, Color.WHITE if ok else Color(0.35, 0.35, 0.45))
				var cdu: float = p._ult_cd
				if cdu > 0.0:
					var ku: float = clampf(cdu / maxf(float(u.get("cd", 1.0)), 0.1), 0.0, 1.0)
					draw_rect(Rect2(4, 4 + (size.y - 8) * (1.0 - ku), size.x - 8, (size.y - 8) * ku), Color(0, 0, 0, 0.65))
					var tu := str(ceili(cdu))
					draw_string_outline(f, Vector2(0, size.y / 2 + 7), tu, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 5, Color.BLACK)
					draw_string(f, Vector2(0, size.y / 2 + 7), tu, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)
				draw_rect(r, Orders.ORDERS[u.order].color if cdu <= 0.0 and ok else Color(0.35, 0.35, 0.4), false, 3.0)
			else:
				draw_rect(r, Color(0.3, 0.3, 0.35), false, 2.0)
			draw_string_outline(f, Vector2(5, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
			draw_string(f, Vector2(5, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.85, 0.4))
			return
		if id != "":
			var d: Dictionary = Skills.DEFS[id]
			var usable: bool = p.holds_class(d.class) and not p.dead
			var icon := _icon
			if icon:
				draw_texture_rect(icon, r.grow(-4), false, Color.WHITE if usable else Color(0.35, 0.35, 0.45))
			if not p.holds_class(d.class):
				draw_string_outline(f, Vector2(0, size.y - 6), Skills.CLASS_NAMES[d.class].split(" ")[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, 3, Color.BLACK)
				draw_string(f, Vector2(0, size.y - 6), Skills.CLASS_NAMES[d.class].split(" ")[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(1, 0.6, 0.5))
			var cd: float = p.cooldowns[index]
			if cd > 0.0:
				var k: float = clampf(cd / float(d.cd), 0.0, 1.0)
				draw_rect(Rect2(4, 4 + (size.y - 8) * (1.0 - k), size.x - 8, (size.y - 8) * k), Color(0, 0, 0, 0.65))
				var t := str(ceili(cd)) if cd >= 1.0 else "%.1f" % cd
				draw_string_outline(f, Vector2(0, size.y / 2 + 7), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 5, Color.BLACK)
				draw_string(f, Vector2(0, size.y / 2 + 7), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)
			draw_rect(r, Color(0.85, 0.75, 0.45) if cd <= 0.0 and usable else Color(0.35, 0.35, 0.4), false, 2.0)
		else:
			draw_rect(r, Color(0.3, 0.3, 0.35), false, 2.0)
		draw_string_outline(f, Vector2(5, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
		draw_string(f, Vector2(5, 17), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.7))


func rebind_world() -> void:
	## A 1v1 raider changes worlds: point the minimap at the new one.
	_minimap_tex.atlas = Game.world.minimap_texture
