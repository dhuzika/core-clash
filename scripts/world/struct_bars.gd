class_name StructBars
extends Node2D
## Health bars over buildings: every damaged wall / door / defense / core, the core always
## during a 1v1, and whatever building is under the mouse. Works on both screens in a 1v1
## (the raider's screen gets building health from the host's snapshots).

const VIEW := 30.0 * 32.0


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var w := Game.world
	var p := Game.player
	if w == null or p == null:
		return
	var shown := {}
	for c in w.struct_hp:
		if w.cell_pos(c).distance_to(p.global_position) < VIEW:
			_bar(w, c)
			shown[c] = true
	var mm = Game.match_mgr
	if mm != null and Game.in_match() and mm.core_cell.x > -9999 and not shown.has(mm.core_cell) \
			and w.get_object(mm.core_cell) == Defs.O_CORE:
		_bar(w, mm.core_cell)
		shown[mm.core_cell] = true
	var hc := w.world_to_cell(get_global_mouse_position())
	if not shown.has(hc) and w.structure_max(hc) > 0.0 and Defs.obj(w.get_object(hc)).has("build"):
		_bar(w, hc)


func _bar(w: World, c: Vector2i) -> void:
	var mx := w.structure_max(c)
	if mx <= 0.0:
		return
	var hp := w.structure_hp(c)
	var k := clampf(hp / mx, 0.0, 1.0)
	var core: bool = Defs.obj(w.get_object(c)).get("core", false)
	var mm = Game.match_mgr
	if core and mm != null and Game.in_match():   # the core isn't hit, it's broken: show the break
		k = 1.0 - (float(mm.core_phase) * MatchManager.CORE_BREAK_PHASE + mm.core_break_t) / (MatchManager.CORE_BREAK_PHASE * MatchManager.CORE_BREAK_PHASES)
	var wd := 40.0 if core else 28.0
	var pos := w.cell_pos(c) + Vector2(-wd / 2.0, -38.0 if core else -30.0)
	draw_rect(Rect2(pos, Vector2(wd, 5)), Color(0, 0, 0, 0.85))
	var col := Color(0.35, 0.8, 1.0) if core else (Color(0.85, 0.85, 0.4) if k > 0.5 else Color(1.0, 0.45, 0.3))
	draw_rect(Rect2(pos + Vector2(1, 1), Vector2((wd - 2) * k, 3)), col)
	var f := ThemeDB.fallback_font
	var t := "%d / %d" % [ceili(hp), int(mx)]
	if core and mm != null and Game.in_match():
		t = "Core: " + String(mm.core_state_text())
	draw_string_outline(f, pos + Vector2(-20, -2), t, HORIZONTAL_ALIGNMENT_CENTER, wd + 40, 8, 3, Color(0, 0, 0, 0.9))
	draw_string(f, pos + Vector2(-20, -2), t, HORIZONTAL_ALIGNMENT_CENTER, wd + 40, 8, Color(1, 1, 1))
