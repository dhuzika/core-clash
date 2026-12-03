class_name SkillsPanel
extends PanelContainer
## K window: the knight passive tree (a ring of 7 branches + bridges) and one tab
## per weapon class (learn skills, put actives in Q/W/E/R).

var _tab := "orders"
var _tabs: HBoxContainer
var _body: Control
var _info: Label
var _points: Label


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.075, 0.07, 0.97)
	sb.border_color = Color(0.45, 0.4, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)
	position = Vector2(20, 20)
	custom_minimum_size = Vector2(920, 660)
	var vb := VBoxContainer.new()
	add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	_tabs = HBoxContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_tabs)
	_build_tabs()
	var close := Button.new()
	close.text = " X "
	close.pressed.connect(func(): visible = false)
	top.add_child(close)
	_points = Label.new()
	_points.add_theme_font_size_override("font_size", 16)
	vb.add_child(_points)
	_body = Control.new()
	_body.custom_minimum_size = Vector2(900, 520)
	_body.clip_contents = true
	vb.add_child(_body)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(900, 48)
	_info.add_theme_font_size_override("font_size", 14)
	vb.add_child(_info)
	visible = false


var _tab_class := ""


func _build_tabs() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	_tab_class = Game.player.char_class
	for t in ["orders"] + Skills.classes_for(_tab_class):
		var b := Button.new()
		b.text = ("%s Orders" % Game.player.class_title()) if t == "orders" else Skills.CLASS_NAMES[t]
		b.toggle_mode = true
		b.pressed.connect(func(): _tab = t; refresh())
		_tabs.add_child(b)
	if _tab != "orders" and not _tab in Skills.classes_for(_tab_class):
		_tab = "orders"


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


func refresh() -> void:
	var p := Game.player
	if _tab_class != p.char_class:
		_build_tabs()
	var names: Array = ["orders"] + Skills.classes_for(p.char_class)
	for i in mini(_tabs.get_child_count(), names.size()):
		var t: String = names[i]
		_tabs.get_child(i).button_pressed = t == _tab
	for c in _body.get_children():
		c.queue_free()
	if _tab == "orders":
		_orders_tab()
	else:
		_weapon_tab(_tab)


func _orders_tab() -> void:
	var p := Game.player
	var main := Orders.main_order(p.orders)
	_points.text = p.class_title() + " points: %d   (1 per level, no respec)   ·   Main Order: %s   ·   others stop at %d" % [
		p.knight_points(), Orders.ORDERS[main].name if main != "" else "none yet (the first past %d)" % Orders.SECONDARY_CAP, Orders.SECONDARY_CAP]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size = Vector2(900, 520)
	_body.add_child(row)
	for o in p.orders:
		var od: Dictionary = Orders.ORDERS[o]
		var n: int = p.orders[o]
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(293, 520)
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		var title := Label.new()
		title.text = "%s   %d / %d" % [od.name, n, Orders.PATH_LEN]
		title.add_theme_font_size_override("font_size", 17)
		title.modulate = od.color
		col.add_child(title)
		var bar := ProgressBar.new()
		bar.max_value = Orders.PATH_LEN
		bar.value = n
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(290, 8)
		col.add_child(bar)
		var why := Orders.can_add(o, p.orders)
		var add := Button.new()
		add.text = "+1 point" if why == "" else why.split(" — ")[0]
		add.disabled = why != "" or p.knight_points() <= 0
		if n < Orders.PATH_LEN and why == "":
			var nxt := n + 1
			var info: String = ("%s — %s" % [Orders.milestone_at(o, nxt).name, Orders.milestone_at(o, nxt).desc]) if Orders.is_milestone(nxt) else String(Orders.minor_at(o, nxt)[2])
			add.tooltip_text = "Next: " + info
			add.mouse_entered.connect(func(): show_info("Next point in %s: %s" % [od.name, info]))
		add.pressed.connect(func():
			if p.add_order_point(o):
				refresh())
		col.add_child(add)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(293, 420)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 2)
		scroll.add_child(list)
		if o == "elemental" and n >= Orders.MINI_ULT_AT and p.element == "":   # the forever choice (from the mini ultimate on)
			var pick := Label.new()
			pick.text = "Choose your element (forever):"
			pick.modulate = od.color
			col.add_child(pick)
			var er := HBoxContainer.new()
			for el in Orders.ELEMENTS:
				var eb := Button.new()
				eb.text = Orders.ELEMENT_NAMES[el]
				eb.modulate = Orders.ELEMENT_COLORS[el]
				eb.custom_minimum_size = Vector2(92, 30)
				eb.tooltip_text = "\n".join(Orders.ELEMENT_ULTS[el].map(func(u): return "%s — %s" % [u.name, u.desc]))
				eb.mouse_entered.connect(func(): show_info("%s: %s" % [Orders.ELEMENT_NAMES[el], ", ".join(Orders.ELEMENT_ULTS[el].map(func(u): return u.name))]))
				eb.pressed.connect(func():
					p.choose_element(el)
					refresh())
				er.add_child(eb)
			col.add_child(er)
			# right under the +1 button: below the milestone list it would be cut off the window
			col.move_child(pick, scroll.get_index())
			col.move_child(er, scroll.get_index())
			scroll.custom_minimum_size.y = 360
		elif o == "elemental" and p.element != "":
			var tag := Label.new()
			tag.text = "Element: %s" % Orders.ELEMENT_NAMES[p.element]
			tag.modulate = Orders.ELEMENT_COLORS[p.element]
			col.add_child(tag)
			col.move_child(tag, scroll.get_index())
			scroll.custom_minimum_size.y = 395
		var ms: Dictionary = od.milestones
		var keys := ms.keys()
		keys.sort()
		for k in keys:
			var m: Dictionary = ms[k]
			if m.has("element_ult") and p.element != "":   # show the chosen element's ultimate
				m = m.duplicate()
				var eu := Orders.element_ult(p.element, int(m.element_ult))
				m["name"] = eu.name
				m["desc"] = eu.desc
			var l := Label.new()
			var got := n >= int(k)
			var tag := "R" if m.get("ult", false) else "•"
			l.text = "%s %2d  %s %s" % ["✔" if got else " ", k, tag, m.name]
			l.modulate = od.color if got else (Color(1, 0.85, 0.4) if m.get("ult", false) else Color(0.7, 0.7, 0.75))
			l.mouse_filter = Control.MOUSE_FILTER_STOP
			l.tooltip_text = m.desc
			l.mouse_entered.connect(func(): show_info("%s (%d points) — %s" % [m.name, k, m.desc]))
			list.add_child(l)
	var u := p.current_ultimate()
	_info.text = "R ultimate: %s" % ("%s — %s" % [u.name, u.desc] if not u.is_empty() else "none yet (15 points in a sub-class: a mini version of its first ultimate; 25: the real one).")


func show_info(t: String) -> void:
	_info.text = t


func _weapon_tab(cls: String) -> void:
	var p := Game.player
	var lvl: int = p.weapon_level[cls]
	var maxed := lvl >= Player.MAX_WEAPON_LEVEL
	_points.text = "%s level %d   %s   ·   points: %d   ·   %s" % [
		Skills.CLASS_NAMES[cls], lvl, "(max)" if maxed else "%d / %d xp" % [p.weapon_xp[cls], Skills.xp_to_next(lvl)],
		p.weapon_points(cls), "holding one ✔" if p.holds_class(cls) else "you're not holding one (skills won't work)"]
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(900, 520)
	_body.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)
	if p.class_complete(cls):
		var done := Label.new()
		done.text = "All %s skills learned! Spend points to upgrade your active skills (3 ranks each): same skill, just better." % Skills.CLASS_NAMES[cls]
		done.modulate = Color(1, 0.85, 0.4)
		vb.add_child(done)
	for tier in [1, 2, 3, 4]:
		var head := Label.new()
		head.text = "— Weapon level %d —" % Skills.TIER_LEVEL[tier]
		head.modulate = Skills.CLASS_COLORS[cls]
		vb.add_child(head)
		for id in Skills.of_class(cls):
			var d: Dictionary = Skills.DEFS[id]
			if d.tier != tier:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(36, 36)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.texture = SkillsPanel.skill_icon(id)
			row.add_child(icon)
			var owned: bool = p.skills_owned.has(id)
			var rk: int = p.skill_rank(id)
			var rd := Skills.ranked(id, rk)
			var b := Button.new()
			b.custom_minimum_size = Vector2(500, 36)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var kind := "passive" if d.kind == "passive" else "active  ·  %.1fs" % float(rd.cd)
			var stars := ("  " + "★".repeat(rk) + "☆".repeat(Skills.MAX_RANK - rk)) if d.kind != "passive" and p.class_complete(cls) else ""
			b.text = "%s%s%s   (%s)" % ["✔ " if owned else "", d.name, stars, kind]
			b.disabled = owned or p.can_learn_skill(id) != ""
			b.tooltip_text = "%s%s\n%s%s" % [d.name, "  (passive)" if d.kind == "passive" else "  ·  %.1fs cooldown" % float(rd.cd),
				d.desc, ("\nRank %d/%d" % [rk, Skills.MAX_RANK]) if rk > 0 else ""]
			b.mouse_entered.connect(func(): show_info("%s — %s%s" % [d.name, d.desc, "" if owned else "   [" + (p.can_learn_skill(id) if p.can_learn_skill(id) != "" else "click to learn") + "]"]))
			b.pressed.connect(func():
				if p.learn_skill(id):
					refresh())
			row.add_child(b)
			if owned and d.kind != "passive" and p.class_complete(cls) and rk < Skills.MAX_RANK:
				var up := Button.new()
				up.text = "Upgrade"
				up.disabled = p.can_upgrade_skill(id) != ""
				var why := p.can_upgrade_skill(id)
				up.tooltip_text = "Rank %d: %s" % [rk + 1, Skills.rank_text(id)]
				up.mouse_entered.connect(func(): show_info("Upgrade %s to rank %d/%d (1 point): %s%s" % [d.name, rk + 1, Skills.MAX_RANK, Skills.rank_text(id), "" if why == "" else "   [" + why + "]"]))
				up.pressed.connect(func():
					if p.upgrade_skill(id):
						refresh())
				row.add_child(up)
			if owned and d.kind != "passive":
				for slot in 3:
					var sbtn := Button.new()
					sbtn.text = ["Q", "W", "E"][slot]
					sbtn.toggle_mode = true
					sbtn.button_pressed = p.loadout[slot] == id
					sbtn.tooltip_text = "Put %s on %s" % [d.name, sbtn.text]
					sbtn.pressed.connect(func():
						p.set_loadout(slot, id)
						refresh())
					row.add_child(sbtn)


static func skill_icon(id: String) -> Texture2D:
	var d: Dictionary = Skills.DEFS.get(id, {})
	if d.is_empty():
		return null
	var p := "res://assets/skills/%s.png" % (("passive_" + d.class) if d.kind == "passive" else id)
	return load(p) if ResourceLoader.exists(p) else null


