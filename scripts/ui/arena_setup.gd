class_name ArenaSetup
extends CanvasLayer
## Arena vs Bot / Raid vs Bot setup: pick your build and the bot's (class, sub-class, weapon,
## off-hand, element; and the bot's Q/W/E or random). Both are level 30 with everything maxed.
## Raid also picks the base size. Opened from the main menu, and with F2 during the mode.

var mode := "arena"   # arena / raid (a running Raid vs Bot opens it in raid mode)
var _sides := {}   # "you" / "bot" -> {char, order, main, off, element, skills: [OptionButton x3], ...}
var _size: OptionButton
const SIZE_CHOICES := ["random", "small", "medium", "large"]


func _ready() -> void:
	layer = 56
	process_mode = Node.PROCESS_MODE_ALWAYS
	if RaidMode.current != null:
		mode = "raid"
	get_tree().paused = true
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.06, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-430, -270)
	vb.custom_minimum_size = Vector2(860, 540)
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)
	var title := Label.new()
	title.text = "Raid vs Bot" if mode == "raid" else "Arena vs Bot"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	vb.add_child(title)
	var info := Label.new()
	info.text = "A 1v1 on a flat field. Both fighters are level 30 with every skill learned and maxed, all 30 points in the sub-class, the best common weapon of its class, iron armor, boots and two rings."
	if mode == "raid":
		info.text = "Raid a random bot base like the raider in a 1v1: 6 minutes, 3 lives, 4 Siege Bombs. Break in, then right click the core and hold still 2 × 15s. The bot defends inside. Both are level 30 with everything maxed."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var am = RaidMode.current if mode == "raid" else ArenaMode.current
	_column(row, "you", "YOU", am.you if am != null else {"char": "knight", "order": "bastion", "main": "sword", "off": "shield"})
	_column(row, "bot", "BOT", am.foe if am != null else {"char": "mage", "order": "elemental", "main": "staff", "off": ""})
	if am != null:
		for i in 3:
			_select_skill("bot", i, String(am.bot_slots[i]))
	if mode == "raid":
		var srow := HBoxContainer.new()
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		var sl := Label.new()
		sl.text = "Base size:  "
		srow.add_child(sl)
		_size = OptionButton.new()
		_size.custom_minimum_size = Vector2(200, 32)
		for k in SIZE_CHOICES:
			_size.add_item(k.capitalize())
		_size.select(maxi(0, SIZE_CHOICES.find(am.base_size if am != null else "random")))
		srow.add_child(_size)
		vb.add_child(srow)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vb.add_child(buttons)
	_button(buttons, "Raid!" if mode == "raid" else "Fight!", _fight)
	_button(buttons, "Random bot", _random_bot)
	if am != null:
		_button(buttons, "Resume", _close)
	else:
		_button(buttons, "Back", func():
			queue_free()
			get_tree().current_scene.add_child(MainMenu.new()))
	_button(buttons, "Quit game", func(): get_tree().quit())


func _button(parent: Control, t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(150, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(f)
	parent.add_child(b)


func _labeled(parent: Control, t: String) -> OptionButton:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = t
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(260, 32)
	h.add_child(ob)
	parent.add_child(h)
	return ob


func _column(parent: Control, key: String, title: String, b: Dictionary) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	col.add_child(t)
	var s := {}
	s.char = _labeled(col, "Class")
	s.order = _labeled(col, "Sub-class")
	s.main = _labeled(col, "Weapon")
	s.off = _labeled(col, "Off-hand")
	s.element = _labeled(col, "Element")
	s.element_row = s.element.get_parent()
	for el in ["random", "fire", "water", "air"]:
		s.element.add_item(el.capitalize())
	s.skills = []
	if key == "bot":
		var sl := Label.new()
		sl.text = "Bot skills (Q / W / E):"
		col.add_child(sl)
		for i in 3:
			s.skills.append(_labeled(col, ["Q", "W", "E"][i]))
	else:
		var tip := Label.new()
		tip.text = "Your Q / W / E: change them in the arena with Tab."
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(370, 0)
		col.add_child(tip)
	_sides[key] = s
	for c in DuelKit.CHARS:
		s.char.add_item(DuelKit.CHAR_NAMES[c])
	s.char.select(maxi(0, DuelKit.CHARS.find(String(b.char))))
	s.char.item_selected.connect(func(_i): _refill(key, {}))
	s.main.item_selected.connect(func(_i): _refill_off(key, _off_on(key)); _refill_skills(key))
	s.off.item_selected.connect(func(_i): _refill_skills(key))
	s.order.item_selected.connect(func(_i): _show_element(key))
	_refill(key, b)
	if String(b.get("element", "")) in ["fire", "water", "air"]:
		s.element.select(["random", "fire", "water", "air"].find(String(b.element)))


func _char(key: String) -> String:
	return DuelKit.CHARS[_sides[key].char.selected]


func _refill(key: String, b: Dictionary) -> void:
	## A new class: refill its sub-classes and weapons.
	var s: Dictionary = _sides[key]
	var c := _char(key)
	s.order.clear()
	for o in DuelKit.ORDERS_OF[c]:
		s.order.add_item(Orders.ORDERS[o].name)
	s.order.select(maxi(0, DuelKit.ORDERS_OF[c].find(String(b.get("order", "")))))
	s.main.clear()
	for m in DuelKit.MAINS[c]:
		s.main.add_item(Skills.CLASS_NAMES[m])
	s.main.select(maxi(0, DuelKit.MAINS[c].find(String(b.get("main", "")))))
	_refill_off(key, String(b.get("off", DuelKit.OFFHAND[c])) != "")
	_refill_skills(key)
	_show_element(key)


func _refill_off(key: String, want_on: bool) -> void:
	## Off-hand: the class's (shield / quiver / tome) or none. Two-handed weapons: none.
	var s: Dictionary = _sides[key]
	var c := _char(key)
	s.off.clear()
	if DuelKit.offhand_allowed(c, _main(key)):
		s.off.add_item(Skills.CLASS_NAMES[DuelKit.OFFHAND[c]])
		s.off.add_item("None")
		s.off.select(0 if want_on else 1)
	else:
		s.off.add_item("None (two-handed)")
		s.off.select(0)


func _off_on(key: String) -> bool:
	var ob: OptionButton = _sides[key].off
	return ob.item_count == 0 or ob.get_item_text(ob.selected) != "None"


func _main(key: String) -> String:
	return DuelKit.MAINS[_char(key)][maxi(0, _sides[key].main.selected)]


func _show_element(key: String) -> void:
	var s: Dictionary = _sides[key]
	s.element_row.visible = DuelKit.ORDERS_OF[_char(key)][maxi(0, s.order.selected)] == "elemental"


func _refill_skills(key: String) -> void:
	var s: Dictionary = _sides[key]
	if s.skills.is_empty():
		return
	var pool := DuelKit.skill_pool(build(key))
	for ob in s.skills:
		var keep: String = String(ob.get_item_metadata(ob.selected)) if ob.item_count > 0 and ob.selected >= 0 else ""
		ob.clear()
		ob.add_item("Random")
		ob.set_item_metadata(0, "")
		for id in pool:
			ob.add_item(Skills.DEFS[id].name)
			ob.set_item_metadata(ob.item_count - 1, id)
		ob.select(maxi(0, pool.find(keep) + 1) if keep != "" else 0)


func _select_skill(key: String, i: int, id: String) -> void:
	var ob: OptionButton = _sides[key].skills[i]
	for k in ob.item_count:
		if String(ob.get_item_metadata(k)) == id:
			ob.select(k)
			return


func build(key: String) -> Dictionary:
	var s: Dictionary = _sides[key]
	var c := _char(key)
	var m := _main(key)
	var off: String = DuelKit.OFFHAND[c] if DuelKit.offhand_allowed(c, m) and s.off.selected == 0 else ""
	return {"char": c, "order": DuelKit.ORDERS_OF[c][maxi(0, s.order.selected)], "main": m, "off": off,
		"element": "" if s.element.selected <= 0 else ["random", "fire", "water", "air"][s.element.selected]}


func _random_bot() -> void:
	var s: Dictionary = _sides["bot"]
	s.char.select(randi() % DuelKit.CHARS.size())
	_refill("bot", {})
	s.order.select(randi() % s.order.item_count)
	s.main.select(randi() % s.main.item_count)
	_refill_off("bot", true)
	_refill_skills("bot")
	_show_element("bot")


func _fight() -> void:
	var slots := []
	for ob in _sides["bot"].skills:
		slots.append(String(ob.get_item_metadata(ob.selected)))
	if mode == "raid":
		var rm := RaidMode.current
		if rm == null:
			rm = RaidMode.new()
			get_tree().current_scene.add_child(rm)
		get_tree().paused = false
		rm.begin(build("you"), build("bot"), slots, SIZE_CHOICES[maxi(0, _size.selected)])
		queue_free()
		return
	var am := ArenaMode.current
	var first := am == null
	if first:
		am = ArenaMode.new()
		get_tree().current_scene.add_child(am)
	get_tree().paused = false
	am.begin(build("you"), build("bot"), slots)
	if first:
		Game.message("ARENA vs BOT. Right click the bot to attack, Q/W/E skills, R ultimate, Tab to change your skills. F2: change builds.", Color(0.6, 1, 0.8))
	queue_free()


func _close() -> void:
	get_tree().paused = false
	queue_free()
