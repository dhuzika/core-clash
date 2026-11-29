class_name ClassSelect
extends CanvasLayer
## The first screen: pick a class. Each class group lives in its own world;
## this is the Medieval world (Knight now, Mage and Archer later).

signal chosen(cls: String)


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.06, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-420, -230)
	vb.custom_minimum_size = Vector2(840, 460)
	vb.add_theme_constant_override("separation", 18)
	add_child(vb)
	var title := Label.new()
	title.text = "Medieval World — choose your class"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	vb.add_child(title)
	var cm := CheckBox.new()
	cm.text = "Creative mode  (F1: give items, levels, spawn creatures, god mode...  T: teleport to mouse)"
	cm.button_pressed = Game.creative
	cm.toggled.connect(func(on): Game.creative = on)
	var cmr := CenterContainer.new()
	cmr.add_child(cm)
	vb.add_child(cmr)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	for c in [
		["knight", "Knight", "Three orders:\nBastion — the protector\nBlood — the risk-taker\nConstellation — the mystic\n+ 6 weapon skill trees", true],
		["mage", "Mage", "Three orders:\nNecromancer — the dead rise for you\nElemental — fire, water or air\nChronomancer — time magic\n+ 6 weapon skill trees", true],
		["archer", "Archer", "Three orders:\nSylph — wind and fairies\nOutrider — the horse archer\nTrickster — traps and poison\n+ 6 weapon skill trees", true]]:
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(260, 300)
		var name := Label.new()
		name.text = c[1]
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.add_theme_font_size_override("font_size", 24)
		card.add_child(name)
		var img := TextureRect.new()
		img.custom_minimum_size = Vector2(260, 130)
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var at := AtlasTexture.new()
		at.atlas = load("res://assets/creatures/%s.png" % {"archer": "archer", "mage": "mage"}.get(c[0], "player"))
		at.region = Rect2(0, 0, 32, 32)
		img.texture = at
		img.modulate = Color.WHITE if c[3] else Color(0.3, 0.3, 0.3)
		card.add_child(img)
		var desc := Label.new()
		desc.text = String(c[2])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.custom_minimum_size = Vector2(260, 90)
		card.add_child(desc)
		var b := Button.new()
		b.text = "Play" if c[3] else "Coming soon"
		b.disabled = true
		if c[3]:  # becomes clickable after a moment (ignores stray clicks when the window opens)
			get_tree().create_timer(0.5, true).timeout.connect(func(): b.disabled = false)
		b.custom_minimum_size = Vector2(0, 44)
		var cls: String = c[0]
		b.pressed.connect(func(): _show_weapons(cls))
		card.add_child(b)
		row.add_child(card)
	get_tree().paused = true


var _weapon_panel: Control


func _show_weapons(cls: String) -> void:
	## Step 2: pick your starting (apprentice) weapon. Its skill goes on Q and you can level it from the start.
	if _weapon_panel:
		_weapon_panel.queue_free()
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.09, 0.98)
	sb.border_color = Color(0.5, 0.45, 0.32)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-430, -250)
	panel.custom_minimum_size = Vector2(860, 500)
	add_child(panel)
	_weapon_panel = panel
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "%s — choose your starting weapon" % {"archer": "Archer", "mage": "Mage"}.get(cls, "Knight")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)
	var sub_t := Label.new()
	sub_t.text = "You get its apprentice version and its first skill on Q, so you can start leveling that weapon type right away.\nYou can still use and learn every other weapon of your class later."
	sub_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_t.modulate = Color(0.8, 0.8, 0.85)
	vb.add_child(sub_t)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)
	for wc in Skills.classes_for(cls):
		var item: String = Player.APPRENTICE[wc]
		var starter: String = Skills.STARTERS[wc]
		var b := Button.new()
		b.custom_minimum_size = Vector2(268, 120)
		b.icon = Items.icon(item)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s\nQ: %s" % [Skills.CLASS_NAMES[wc], Items.name_of(item), Skills.DEFS[starter].name]
		b.tooltip_text = "%s\n\nStarting skill — %s: %s" % [Items.describe(item), Skills.DEFS[starter].name, Skills.DEFS[starter].desc]
		b.add_theme_color_override("font_color", Skills.CLASS_COLORS[wc].lerp(Color.WHITE, 0.5))
		if wc == Player.DEFAULT_START.get(cls, ""):
			b.text += "   (classic)"
		b.pressed.connect(func(): _pick(cls, wc))
		grid.add_child(b)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 36)
	back.pressed.connect(func():
		panel.queue_free()
		_weapon_panel = null)
	var br := CenterContainer.new()
	br.add_child(back)
	vb.add_child(br)


func _pick(cls: String, start := "") -> void:
	get_tree().paused = false
	Game.player.become_class(cls, start)
	chosen.emit(cls)
	if cls == "mage":
		Game.message("You are a Mage. Press Tab for your skill trees. Right click to cast bolts; your skills depend on the staff, wand, scepter, ritual dagger, rune stones or tome you hold.", Color(1, 0.9, 0.6))
	elif cls == "archer":
		Game.message("You are an Archer. Press Tab for your skill trees. Right click to shoot; your skills depend on the weapon you hold.", Color(1, 0.9, 0.6))
	else:
		Game.message("You are a Knight. Press Tab for your skill trees. Your skills depend on the weapon you hold.", Color(1, 0.9, 0.6))
	if Game.creative:
		Game.message("CREATIVE MODE: F1 opens the creative panel, T teleports to the mouse.", Color(0.5, 1, 0.7))
	queue_free()
