class_name MainMenu
extends CanvasLayer
## First screen: Single player, or a 1v1 / 2v2 over LAN (Radmin VPN / Hamachi work too).
##   Host 1v1  -> you DEFEND. Share your IP; when your friend joins, press Start.
##   Join 1v1  -> you ATTACK. Type the host's IP.
##   Host 2v2  -> your team DEFENDS: your island runs on your computer, your teammate joins it.
##   Join 2v2  -> pick DEFENDER (the host's teammate) or ATTACKER (the first attacker runs the attackers' island).

var _box: VBoxContainer
var _status: Label
var _ip: LineEdit
var _start: Button
var _prep: SpinBox
var _world: OptionButton
var _roster: Label
var _mode := "1v1"
var cfg_override := {}   # tests: shorter phases
const WORLD_CHOICES := [["choice", "Each player picks their world"], ["medieval", "Both in the Medieval world"], ["scifi", "Both in the Sci-fi world"]]
const WORLD_CHOICES_2V2 := [["choice", "Each team's island host picks"], ["medieval", "Both islands Medieval"], ["scifi", "Both islands Sci-fi"]]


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
	_box.position = Vector2(-260, -260)
	_box.custom_minimum_size = Vector2(520, 520)
	_box.add_theme_constant_override("separation", 12)
	add_child(_box)
	get_tree().paused = true
	Net.status_changed.connect(func(t): if is_instance_valid(_status): _status.text = t)
	Net.connected.connect(_on_connected)
	Net.roster_changed.connect(_on_roster)
	_main()


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()
	_status = null
	_roster = null
	_start = null


func _title(t: String, size: int = 36) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	_box.add_child(l)


func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 42)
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
	_button("Host 1v1  (you defend)", _host.bind("1v1"))
	_button("Join 1v1  (you attack)", _join)
	_button("Host 2v2  (your team defends)", _host.bind("2v2"))
	_button("Join 2v2  (pick defender or attacker)", _join_2v2)
	_button("Quit", func(): get_tree().quit())


func _host(m: String) -> void:
	_mode = m
	var err := Net.host(Net.PORT, m)
	_clear()
	_title("Hosting a %s" % m)
	if err != "":
		_text(err)
		_button("Back", _main)
		return
	var ips := Net.local_ips()
	_text("You are the DEFENDER. Your friend joins with one of these IPs:" if m == "1v1" else
		"Your team DEFENDS: your island runs here and your teammate plays on it. Your 3 friends join with one of these IPs:")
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
	for wc in (WORLD_CHOICES if m == "1v1" else WORLD_CHOICES_2V2):
		_world.add_item(wc[1])
	wrow.add_child(_world)
	_box.add_child(wrow)
	if m == "2v2":
		_roster = _text("")
		_roster.add_theme_font_size_override("font_size", 16)
		_on_roster()
	_status = _text("Waiting for your friend..." if m == "1v1" else "Waiting for 1 defender and 2 attackers...")
	_start = _button("Start the match", _start_match)
	_start.disabled = true
	_button("Back", func(): Net.leave(); _main())


func _join() -> void:
	_mode = "1v1"
	_clear()
	_title("Join a 1v1")
	_text("You are the ATTACKER. Type the host's IP (their Radmin VPN IP, 26.x.x.x, or their LAN IP):")
	_ip_field()
	_button("Connect", func():
		var err := Net.join(_ip.text)
		_status.text = err if err != "" else "Connecting to %s..." % _ip.text)
	_status = _text("")
	_button("Back", func(): Net.leave(); _main())


func _join_2v2() -> void:
	_mode = "2v2"
	_clear()
	_title("Join a 2v2")
	_text("Type the host's IP (their Radmin VPN IP, 26.x.x.x, or their LAN IP), then pick your team.")
	_ip_field()
	_text("DEFENDER: you play on the host's island and defend their core together.\nATTACKER: the first attacker to join runs the attackers' island; the second plays on it. When prep ends you raid together.")
	_button("Join as DEFENDER  (the host's teammate)", _connect_2v2.bind("defender"))
	_button("Join as ATTACKER", _connect_2v2.bind("attacker"))
	_roster = _text("")
	_status = _text("")
	_button("Back", func(): Net.leave(); _main())


func _connect_2v2(team: String) -> void:
	Net.leave()
	var err := Net.join(_ip.text, Net.PORT, "2v2", team)
	_status.text = err if err != "" else "Connecting to %s as %s..." % [_ip.text, team.to_upper()]


func _ip_field() -> void:
	_ip = LineEdit.new()
	_ip.placeholder_text = "26.123.45.67"
	_ip.custom_minimum_size = Vector2(0, 40)
	_box.add_child(_ip)


func _on_connected() -> void:
	if Net.is_host and _start and _mode == "1v1":
		_start.disabled = false


func _on_roster() -> void:
	if not is_instance_valid(_roster):
		return
	var defs := []
	var atts := []
	for p in Net.roster:
		var who := "Host" if int(p) == 1 else "Player %d" % int(p)
		if int(p) == Net.my_id():
			who += " (you)"
		if Net.roster[p] == "defender":
			defs.append(who)
		else:
			atts.append(who + ("  · runs the island" if int(p) == Net.captain() else ""))
	_roster.text = "DEFENDERS (%d/2): %s\nATTACKERS (%d/2): %s" % [defs.size(), ", ".join(defs) if not defs.is_empty() else "-",
		atts.size(), ", ".join(atts) if not atts.is_empty() else "-"]
	if Net.is_host and _start and _mode == "2v2":
		_start.disabled = not Net.roster_full()
		if _status:
			_status.text = "Everyone's here: start when ready!" if Net.roster_full() else "Waiting for 1 defender and 2 attackers..."


func _start_match() -> void:
	var prep := float(_prep.value) * 60.0
	var wc: Array = WORLD_CHOICES if _mode == "1v1" else WORLD_CHOICES_2V2
	var cfg := {"prep": prep, "stage": 300.0, "raid": 360.0, "world": wc[_world.selected][0]}
	cfg.merge(cfg_override, true)
	Net.start_match(cfg)


func close_for_match() -> void:
	queue_free()
	var cs := ClassSelect.new()
	cs.chosen.connect(func(_c): if Game.match_mgr: Game.match_mgr.on_class_chosen())
	get_parent().add_child(cs)
