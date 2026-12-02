class_name MainMenu
extends CanvasLayer
## First screen: Single player, or a 1v1 over LAN (Radmin VPN / Hamachi work too).
##   Host 1v1  -> you DEFEND. Share your IP; when your friend joins, press Start.
##   Join 1v1  -> you ATTACK. Type the host's IP.

var _box: VBoxContainer
var _status: Label
var _ip: LineEdit
var _start: Button
var _prep: SpinBox
var _world: OptionButton
const WORLD_CHOICES := [["choice", "Each player picks their world"], ["medieval", "Both in the Medieval world"], ["scifi", "Both in the Sci-fi world"]]


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("main_menu")
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.06, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.position = Vector2(-260, -230)
	_box.custom_minimum_size = Vector2(520, 460)
	_box.add_theme_constant_override("separation", 14)
	add_child(_box)
	get_tree().paused = true
	Net.status_changed.connect(func(t): if _status: _status.text = t)
	Net.connected.connect(_on_connected)
	_main()


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()


func _title(t: String, size: int = 36) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	_box.add_child(l)


func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(f)
	_box.add_child(b)
	return b


func _text(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	return l


func _main() -> void:
	_clear()
	_title("CORE CLASH", 48)
	_button("Single player", func():
		queue_free()
		get_parent().add_child(ClassSelect.new()))
	_button("Arena vs Bot  (practice 1v1, level 30 maxed)", func():
		queue_free()
		get_parent().add_child(ArenaSetup.new()))
	_button("Raid vs Bot  (raid a random bot base)", func():
		queue_free()
		var rs := ArenaSetup.new()
		rs.mode = "raid"
		get_parent().add_child(rs))
	_button("Host 1v1  (you defend)", _host)
	_button("Join 1v1  (you attack)", _join)
	_button("Quit", func(): get_tree().quit())


func _host() -> void:
	var err := Net.host()
	_clear()
	_title("Hosting a 1v1")
	if err != "":
		_text(err)
		_button("Back", _main)
		return
	var ips := Net.local_ips()
	_text("You are the DEFENDER. Your friend joins with one of these IPs:")
	var ipl := _text("\n".join(ips) if not ips.is_empty() else "(no network address found)")
	ipl.add_theme_font_size_override("font_size", 22)
	_text("Radmin VPN addresses start with 26.  ·  Port %d (UDP)." % Net.PORT)
	var row := HBoxContainer.new()
	var pl := Label.new()
	pl.text = "Prep time (minutes):"
	row.add_child(pl)
	_prep = SpinBox.new()
	_prep.min_value = 1
	_prep.max_value = 60
	_prep.value = 30
	row.add_child(_prep)
	_box.add_child(row)
	var wrow := HBoxContainer.new()
	var wl := Label.new()
	wl.text = "Worlds:"
	wrow.add_child(wl)
	_world = OptionButton.new()
	for wc in WORLD_CHOICES:
		_world.add_item(wc[1])
	wrow.add_child(_world)
	_box.add_child(wrow)
	_status = _text("Waiting for your friend...")
	_start = _button("Start the match", _start_match)
	_start.disabled = true
	_button("Back", func(): Net.leave(); _main())


func _join() -> void:
	_clear()
	_title("Join a 1v1")
	_text("You are the ATTACKER. Type the host's IP (their Radmin VPN IP, 26.x.x.x, or their LAN IP):")
	_ip = LineEdit.new()
	_ip.placeholder_text = "26.123.45.67"
	_ip.custom_minimum_size = Vector2(0, 40)
	_box.add_child(_ip)
	_button("Connect", func():
		var err := Net.join(_ip.text)
		_status.text = err if err != "" else "Connecting to %s..." % _ip.text)
	_status = _text("")
	_button("Back", func(): Net.leave(); _main())


func _on_connected() -> void:
	if Net.is_host and _start:
		_start.disabled = false


func _start_match() -> void:
	var prep := float(_prep.value) * 60.0
	Net.start_match({"prep": prep, "stage": 300.0, "raid": 360.0, "world": WORLD_CHOICES[_world.selected][0]})


func close_for_match() -> void:
	queue_free()
	get_parent().add_child(ClassSelect.new())
