class_name SlotUI
extends Panel
## One inventory slot square.

signal clicked(index: int, button: int)
signal hovered(index: int)

var index := 0
var _icon: TextureRect
var _count: Label
var _num: Label
var pvp_tag: Label   # small red "PvP" in the corner: this item is in your PvP tab
var _sb_normal: StyleBoxFlat
var _sb_selected: StyleBoxFlat


func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	_sb_normal = _make_sb(Color(0.33, 0.38, 0.52))
	_sb_selected = _make_sb(Color(1.0, 0.82, 0.3))
	add_theme_stylebox_override("panel", _sb_normal)

	_icon = TextureRect.new()
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 6
	_icon.offset_top = 6
	_icon.offset_right = -6
	_icon.offset_bottom = -6
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)

	_count = _label(14, HORIZONTAL_ALIGNMENT_RIGHT)
	_count.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count.offset_right = -4
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_count)

	_num = _label(10, HORIZONTAL_ALIGNMENT_LEFT)
	_num.position = Vector2(4, 1)
	_num.modulate = Color(1, 1, 1, 0.55)
	add_child(_num)

	pvp_tag = _label(9, HORIZONTAL_ALIGNMENT_RIGHT)
	pvp_tag.text = "PvP"
	pvp_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pvp_tag.position = Vector2(-24, 0)
	pvp_tag.size = Vector2(22, 12)
	pvp_tag.add_theme_color_override("font_color", Color(1, 0.4, 0.3))
	pvp_tag.visible = false
	add_child(pvp_tag)

	gui_input.connect(_on_gui_input)
	mouse_entered.connect(func(): hovered.emit(index))
	mouse_exited.connect(func(): hovered.emit(-1))


func _make_sb(border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.17, 0.85)
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	return sb


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


func set_number(n: String) -> void:
	_num.text = n


var _sb_rarity: Dictionary = {}


func set_item(item: Variant, selected: bool) -> void:
	_icon.texture = Items.icon(item["id"]) if item != null else null
	_count.text = str(item["count"]) if item != null and item["count"] > 1 else ""
	pvp_tag.visible = item != null and Game.hud != null and String(item["id"]) in Game.hud.pvp_items
	if pvp_tag.visible:   # its hotkey = its position in the PvP tab (1-9), or just "PvP" past 9
		var n: int = Game.hud.pvp_number(String(item["id"]))
		pvp_tag.text = str(n) if n > 0 else "PvP"
	var rar: String = Items.get_def(item["id"]).get("rarity", "") if item != null else ""
	if selected:
		add_theme_stylebox_override("panel", _sb_selected)
	elif rar != "":
		if not _sb_rarity.has(rar):
			_sb_rarity[rar] = _make_sb(Items.rarity_color(rar))
			_sb_rarity[rar].set_border_width_all(3)
		add_theme_stylebox_override("panel", _sb_rarity[rar])
	else:
		add_theme_stylebox_override("panel", _sb_normal)


func _on_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT):
		clicked.emit(index, ev.button_index)
		accept_event()
