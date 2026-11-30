class_name ClassSelect
extends CanvasLayer
## The first screen: pick a world, then a class. Each class lives in its own world
## (Player.CLASS_WORLD); picking a class from the other world swaps the map.
## In a 1v1 the host can lock both players to one world (MatchManager.cfg.world).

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
	title.text = "Choose your world and class"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	vb.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	vb.add_child(tabs)
	var locked := allowed_world()
	for wk in Defs.WORLDS:
		var tb := Button.new()
		tb.text = Defs.WORLD_NAMES[wk]
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(220, 40)
		tb.disabled = locked != "" and locked != wk
		tb.button_pressed = wk == (locked if locked != "" else "medieval")
		tb.pressed.connect(func(): _show_world(wk))
		tabs.add_child(tb)
		_tab_buttons[wk] = tb
	var cm := CheckBox.new()
	cm.text = "Creative mode  (F1: give items, levels, spawn creatures, god mode...  T: teleport to mouse)"
	cm.button_pressed = Game.creative
	cm.toggled.connect(func(on): Game.creative = on)
	var cmr := CenterContainer.new()
	cmr.add_child(cm)
	vb.add_child(cmr)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 20)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_row)
	_show_world(locked if locked != "" else "medieval")
	get_tree().paused = true


var _row: HBoxContainer
var _tab_buttons := {}
const CLASS_CARDS := {
	"medieval": [
		["knight", "Knight", "Three orders:\nBastion — the protector\nBlood — the risk-taker\nConstellation — the mystic\n+ 6 weapon skill trees", true],
		["mage", "Mage", "Three orders:\nNecromancer — the dead rise for you\nElemental — fire, water or air\nChronomancer — time magic\n+ 6 weapon skill trees", true],
		["archer", "Archer", "Three orders:\nSylph — wind and fairies\nOutrider — the horse archer\nTrickster — traps and poison\n+ 6 weapon skill trees", true]],
	"scifi": [
		["alien", "Alien", "Three subclasses:\nReptilian — brutal physical power\nGrey — psionic mind powers\nCephalid — tentacles, ink and toxins\n+ 6 weapon skill trees", true],
		["android", "Android", "Three subclasses:\nJuggernaut — the walking fortress\nInfiltrator — cloak, hack, crits\nExterminator — the relentless hunter\n+ 6 weapon skill trees", true],
		["human", "Human", "Coming later", false]],
}


static func allowed_world() -> String:
	## "" = free choice; otherwise the host locked the match to one world.
	if Game.match_mgr != null and is_instance_valid(Game.match_mgr) and Game.in_match():
		var w := String(Game.match_mgr.cfg.get("world", "choice"))
		return "" if w == "choice" else w
	return ""


func _show_world(wk: String) -> void:
	_world_override = ""
	for k in _tab_buttons:
		_tab_buttons[k].button_pressed = k == wk
	for ch in _row.get_children():
		ch.queue_free()
	var row := _row
	for c in CLASS_CARDS[wk]:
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
		var art := "res://assets/creatures/%s.png" % {"archer": "archer", "mage": "mage", "alien": "alien", "android": "android"}.get(c[0], "player")
		at.atlas = load(art) if ResourceLoader.exists(art) else load("res://assets/creatures/player.png")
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
	if wk == "scifi":   # no sci-fi class yet: explore the new world with a medieval class meanwhile
		var prev := VBoxContainer.new()
		prev.custom_minimum_size = Vector2(220, 300)
		var pl := Label.new()
		pl.text = "Preview\n\nExplore the Ruined Colony and the Xeno Wilds now, playing a medieval class, until the Alien is ready."
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.custom_minimum_size = Vector2(220, 200)
		prev.add_child(pl)
		for mc in [["knight", "Knight"], ["archer", "Archer"], ["mage", "Mage"]]:
			var pb := Button.new()
			pb.text = "Explore as %s" % mc[1]
			var mcls: String = mc[0]
			pb.pressed.connect(func():
				_world_override = "scifi"
				_show_weapons(mcls))
			prev.add_child(pb)
		row.add_child(prev)


var _world_override := ""   # sci-fi preview: a medieval class in the sci-fi world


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
	title.text = "%s — choose your starting weapon" % {"archer": "Archer", "mage": "Mage", "alien": "Alien", "android": "Android"}.get(cls, "Knight")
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
	var wk: String = _world_override if _world_override != "" else String(Player.CLASS_WORLD.get(cls, "medieval"))
	if allowed_world() != "":
		wk = allowed_world()
	Game.swap_world(wk)
	Game.player.become_class(cls, start)
	chosen.emit(cls)
	if cls == "android":
		Game.message("You are an Android. Press Tab for your subclasses (Juggernaut, Infiltrator, Technomancer) and weapon skill trees. Your skills depend on the weapon you hold.", Color(1, 0.9, 0.6))
	elif cls == "alien":
		Game.message("You are an Alien. Press Tab for your subclasses (Reptilian, Grey, Cephalid) and weapon skill trees. Your skills depend on the alien weapon you hold.", Color(1, 0.9, 0.6))
	elif cls == "mage":
		Game.message("You are a Mage. Press Tab for your skill trees. Right click to cast bolts; your skills depend on the staff, wand, scepter, ritual dagger, rune stones or tome you hold.", Color(1, 0.9, 0.6))
	elif cls == "archer":
		Game.message("You are an Archer. Press Tab for your skill trees. Right click to shoot; your skills depend on the weapon you hold.", Color(1, 0.9, 0.6))
	else:
		Game.message("You are a Knight. Press Tab for your skill trees. Your skills depend on the weapon you hold.", Color(1, 0.9, 0.6))
	if Game.creative:
		Game.message("CREATIVE MODE: F1 opens the creative panel, T teleports to the mouse.", Color(0.5, 1, 0.7))
	queue_free()
