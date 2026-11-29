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
		b.pressed.connect(func(): _pick(cls))
		card.add_child(b)
		row.add_child(card)
	get_tree().paused = true


func _pick(cls: String) -> void:
	get_tree().paused = false
	Game.player.become_class(cls)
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
