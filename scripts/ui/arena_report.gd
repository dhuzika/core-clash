class_name ArenaReport
extends CanvasLayer
## The post-fight report of an arena round: what you took and what you dealt, per skill
## (damage, hits, biggest hit, share, crowd control). Built from CombatLog.
## Enter / "Next round" goes on; F2 changes the builds.

var you: Player
var bot: Player
var title := ""
var fight_time := 0.0
var on_next: Callable
var next_text := "Next round  (Enter)"


func _ready() -> void:
	layer = 57
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.05, 0.93)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 30
	scroll.offset_right = -30
	scroll.offset_top = 20
	scroll.offset_bottom = -20
	add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	vb.add_child(t)
	var took := CombatLog.table(you)
	var dealt := CombatLog.table(bot) if is_instance_valid(bot) else []
	var took_total := _total(took)
	var dealt_total := _total(dealt)
	var sub := Label.new()
	sub.text = "Time %.1fs   ·   You dealt %d   ·   You took %d   ·   Your health left: %d%%" % [fight_time, int(dealt_total), int(took_total),
		int(100.0 * maxf(0.0, you.hp) / you.max_hp) if not you.dead else 0]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	vb.add_child(sub)
	_section(vb, "DAMAGE YOU TOOK  (from the bot)", took, took_total, Color(1, 0.55, 0.5))
	_section(vb, "DAMAGE YOU DEALT  (to the bot)", dealt, dealt_total, Color(0.55, 1, 0.6))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vb.add_child(buttons)
	var nb := Button.new()
	nb.text = next_text
	nb.custom_minimum_size = Vector2(220, 44)
	nb.pressed.connect(_next)
	buttons.add_child(nb)
	var cb := Button.new()
	cb.text = "Change builds  (F2)"
	cb.custom_minimum_size = Vector2(220, 44)
	cb.pressed.connect(_change)
	buttons.add_child(cb)
	nb.grab_focus.call_deferred()


func _total(rows: Array) -> float:
	var s := 0.0
	for r in rows:
		s += float(r.dmg)
	return s


func _section(parent: Control, head: String, rows: Array, total: float, col: Color) -> void:
	var h := Label.new()
	h.text = "%s   —   %d total" % [head, int(total)]
	h.add_theme_font_size_override("font_size", 19)
	h.add_theme_color_override("font_color", col)
	parent.add_child(h)
	if rows.is_empty():
		var none := Label.new()
		none.text = "   nothing"
		parent.add_child(none)
		return
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 3)
	parent.add_child(g)
	for c in ["Skill", "Damage", "Share", "Hits", "Biggest hit", "Crowd control"]:
		_cell(g, c, Color(0.75, 0.75, 0.8), true)
	for r in rows:
		_cell(g, String(r.src), Color(1, 1, 1))
		_cell(g, str(int(r.dmg)) if r.dmg > 0.0 else "-", col)
		var share := float(r.dmg) / total if total > 0.0 else 0.0
		_cell(g, "%d%%  %s" % [int(share * 100.0), _bar(share)] if r.dmg > 0.0 else "-", Color(0.85, 0.85, 0.9))
		_cell(g, str(r.hits) if r.hits > 0 else "-", Color(0.85, 0.85, 0.9))
		_cell(g, str(int(r.biggest)) if r.biggest > 0.0 else "-", Color(0.85, 0.85, 0.9))
		var cc := []
		for k in r.cc:
			cc.append("%s %.1fs" % [CombatLog.CC_NAMES.get(k, k), float(r.cc[k])])
		_cell(g, ", ".join(cc) if not cc.is_empty() else "-", Color(1, 0.85, 0.5))
	# totals of crowd control
	var cc_tot := {}
	for r in rows:
		for k in r.cc:
			cc_tot[k] = float(cc_tot.get(k, 0.0)) + float(r.cc[k])
	if not cc_tot.is_empty():
		var parts := []
		for k in cc_tot:
			parts.append("%s %.1fs" % [CombatLog.CC_NAMES.get(k, k), cc_tot[k]])
		var l := Label.new()
		l.text = "   Crowd control in total: " + ", ".join(parts)
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
		parent.add_child(l)


func _bar(k: float) -> String:
	return "█".repeat(clampi(roundi(k * 12.0), 0, 12))


func _cell(g: GridContainer, text: String, col: Color, bold: bool = false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 15 if bold else 14)
	g.add_child(l)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		_next()
	elif event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		_change()


func _next() -> void:
	get_tree().paused = false
	queue_free()
	if on_next.is_valid():
		on_next.call()


func _change() -> void:
	queue_free()
	get_tree().current_scene.add_child(ArenaSetup.new())   # keeps the game paused until Fight! / Resume
