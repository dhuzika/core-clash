class_name NetView
extends Node2D
## The attacker's screen during staging + raid: draws the defender's world as the host sends it.
## The map itself is rebuilt from the same seed (+ the defender's edits); creatures, projectiles,
## clouds, drops and effects come in snapshots 15 times a second and are drawn as "puppets".
## build_snapshot() runs on the host.

const VIEW_RANGE := 46.0 * 32.0

var _puppets: Dictionary = {}     # instance id -> Puppet
var _drops: Dictionary = {}       # drop id -> Sprite2D
var _shots: Array = []            # [pos, vel, style, color, radius]
var _zones: Array = []            # [kind, pos, radius, color]
var _since := 0.0
var raider_id := 0
# our own character moves right away on our screen (prediction); the host corrects it
var self_speed := 125.0
var self_busy := false
var _pred: Array[Vector2] = []
var _host_pos := Vector2.INF
var _hold_t := 0.0


static func build_snapshot(raider: Player) -> Dictionary:
	var w := Game.world
	var c := raider.global_position
	var creatures := []
	for cr in raider.get_tree().get_nodes_in_group("creatures"):
		if not is_instance_valid(cr) or cr.sprite == null:
			continue
		if cr != raider and cr.global_position.distance_to(c) > VIEW_RANGE:
			continue
		var mount := ""
		var mframe := 0
		if cr is Player and cr.kit != null and cr.kit.mounted:
			mount = cr.kit.horse_look
			mframe = cr.kit._horse.frame
		var sheet: String = cr.sprite.texture.resource_path.get_file().get_basename() if cr.sprite.texture else ""
		creatures.append([cr.get_instance_id(), sheet, cr.global_position.round(), cr.sprite.frame, snappedf(cr.sprite.scale.x, 0.01),
			roundi(cr.sprite.offset.y), cr.sprite.modulate.to_rgba32(), roundi(cr.hp), roundi(cr.max_hp), cr.display_name,
			cr.level, cr.team, cr.disguised, cr.dead or not cr.visible, mount, mframe, String(cr.get("state")) if cr is Enemy else "", cr is Player])
	var shots := []
	var zones := []
	for n in w.overlay.get_children():
		if n.global_position.distance_to(c) > VIEW_RANGE:
			continue
		if n is Projectile:
			shots.append([n.position.round(), n.vel.round(), n.style, n.color.to_rgba32(), roundi(n.hit_radius)])
		elif n is Hazard:
			zones.append([n.position.round(), roundi(n.radius), n.color.to_rgba32()])
		elif n is Tornado:
			zones.append([n.position.round(), roundi(n.radius), Color(0.7, 1, 0.9).to_rgba32()])
		elif n is FairyCourt:
			zones.append([n.position.round(), roundi(n.radius), Color(1, 0.8, 1).to_rgba32()])
		elif n is MirageSnare:
			zones.append([n.position.round(), 8, Color(0.9, 0.6, 1).to_rgba32()])
	var drops := []
	for d in w.floor_items.get_children():
		if d is ItemDrop and d.position.distance_to(c) < VIEW_RANGE:
			drops.append([d.get_instance_id(), d.position.round(), d.item_id])
	var structs := []
	for cell in w.struct_hp:
		if w.cell_pos(cell).distance_to(c) < VIEW_RANGE:
			structs.append([cell, roundi(w.struct_hp[cell])])
	return {"c": creatures, "s": shots, "z": zones, "d": drops, "h": structs, "t": Game.time, "me": raider.get_instance_id()}


# ================================================================ attacker side
var _seen_at: Dictionary = {}   # puppet id -> time last seen
var _clock := 0.0


func apply_creatures(entries: Array) -> void:
	var p := Game.player
	for e in entries:
		var id: int = e[0]
		_seen_at[id] = _clock
		if id == raider_id:
			_apply_self(p, e)
			continue
		var pup: Puppet = _puppets.get(id)
		if pup == null or not is_instance_valid(pup):
			pup = Puppet.new()
			Game.world.ysort.add_child(pup)
			pup.global_position = e[2]
			_puppets[id] = pup
		pup.apply(e)


func apply_snapshot(snap: Dictionary) -> void:
	_since = 0.0
	Game.time = float(snap.t)
	raider_id = int(snap.me)
	for id in _puppets.keys():   # gone for a moment = gone
		if _clock - float(_seen_at.get(id, 0.0)) > 0.5:
			if is_instance_valid(_puppets[id]):
				_puppets[id].queue_free()
			_puppets.erase(id)
			_seen_at.erase(id)
	_shots = snap.s
	_zones = snap.z
	var dseen := {}
	for d in snap.d:
		dseen[d[0]] = true
		if not _drops.has(d[0]) or not is_instance_valid(_drops[d[0]]):
			var spr := Sprite2D.new()
			spr.texture = Items.icon(d[2])
			spr.scale = Vector2(0.5, 0.5)
			spr.z_index = -5
			Game.world.add_child(spr)
			_drops[d[0]] = spr
		_drops[d[0]].position = d[1]
	for id in _drops.keys():
		if not dseen.has(id):
			if is_instance_valid(_drops[id]):
				_drops[id].queue_free()
			_drops.erase(id)
	var w := Game.world
	w.struct_hp.clear()
	for h in snap.h:
		w.struct_hp[h[0]] = h[1]
	queue_redraw()


func _apply_self(p: Player, e: Array) -> void:
	e = e.duplicate()
	e[1] = "res://assets/creatures/%s.png" % e[1] if e[1] != "" else ""
	e[6] = Color.hex(e[6])
	var target: Vector2 = e[2]
	_host_pos = target
	if p.global_position.distance_to(target) > 180.0:   # way off (teleport, knockback): snap
		p.global_position = target
		_pred.clear()
		var cam := p.get_viewport().get_camera_2d()
		if cam:
			cam.reset_smoothing()
	if e[1] != "" and (p.sprite.texture == null or p.sprite.texture.resource_path != e[1]):
		p.sprite.texture = load(e[1])
	p.sprite.frame = e[3]
	p.sprite.offset.y = e[5]
	p.sprite.modulate = e[6]
	if p.kit is ArcherKit:
		p.kit._horse.visible = e[14] != ""
		if e[14] != "":
			if p.kit._horse.texture == null or not p.kit._horse.texture.resource_path.ends_with(String(e[14]) + ".png"):
				p.kit.horse_look = e[14]
				p.kit._set_horse_look()
			p.kit._horse.frame = e[15]


func play_fx(evs: Array) -> void:
	for ev in evs:
		match String(ev[0]):
			"burst": Effect.burst(ev[1], ev[2], ev[3])
			"ring": Effect.ring(ev[1], ev[2], ev[3], ev[4])
			"telegraph": Effect.telegraph(ev[1], ev[2], ev[3], ev[4])
			"arc": Effect.arc(ev[1], ev[2], ev[3], ev[4], ev[5])
			"lane": Effect.lane(ev[1], ev[2], ev[3], ev[4], ev[5])
			"text": Game.float_text(ev[1], ev[2], ev[3])


func puppet_at(m: Vector2) -> int:
	## The creature under the mouse on our screen (its host id), or 0.
	var best := 0
	var bd := 26.0
	for id in _puppets:
		var pup = _puppets[id]
		if not is_instance_valid(pup) or not pup.visible or pup.hidden_bar:
			continue
		var d := minf(m.distance_to(pup.position), m.distance_to(pup.position + Vector2(0, -14)))
		if d < bd:
			bd = d
			best = id
	return best


func predict_move(m: Vector2) -> void:
	var p := Game.player
	if p == null or p.dead:
		return
	_pred = Game.world.find_path_points(p.global_position, m, p.radius)


func stop_prediction() -> void:
	_pred.clear()


func _process(delta: float) -> void:
	_since += delta
	_clock += delta
	var p := Game.player
	if p and _host_pos != Vector2.INF and not p.dead:
		# holding right click keeps walking (like on the host)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not (Game.hud and Game.hud.mouse_over_ui()) and not self_busy:
			_hold_t -= delta
			if _hold_t <= 0.0:
				_hold_t = 0.12
				if puppet_at(p.get_global_mouse_position()) == 0:
					predict_move(p.get_global_mouse_position())
		if not _pred.is_empty() and not self_busy and p.can_move():
			var step := self_speed * delta
			while step > 0.0 and not _pred.is_empty():
				var to: Vector2 = _pred[0] - p.global_position
				if to.length() <= step:
					p.global_position = _pred[0]
					step -= to.length()
					_pred.pop_front()
				else:
					p.global_position += to.normalized() * step
					step = 0.0
			# gently pulled toward where the host says we are
			p.global_position = p.global_position.lerp(_host_pos, minf(1.0, delta * 1.5))
		else:
			_pred.clear()
			p.global_position = p.global_position.lerp(_host_pos, minf(1.0, delta * 12.0))
	queue_redraw()


func _draw() -> void:
	for s in _shots:
		var pos: Vector2 = s[0] + s[1] * _since
		var col := Color.hex(s[3])
		if s[2] == "arrow":
			var d: Vector2 = (s[1] as Vector2).normalized()
			draw_line(pos - d * 12.0, pos, Color(0.55, 0.4, 0.25), 2.0)
			draw_line(pos, pos - d * 3.0 + d.orthogonal() * 3.0, Color(0.85, 0.85, 0.9), 2.0)
			draw_line(pos, pos - d * 3.0 - d.orthogonal() * 3.0, Color(0.85, 0.85, 0.9), 2.0)
		else:
			draw_circle(pos, float(s[4]) + 2.0, Color(col, 0.5))
			draw_circle(pos, float(s[4]) * 0.6, Color(1, 1, 1, 0.9))
	for z in _zones:
		var col := Color.hex(z[2])
		draw_set_transform(z[0], 0, Vector2(1, 0.75))
		draw_circle(Vector2.ZERO, float(z[1]), Color(col, 0.18))
		draw_arc(Vector2.ZERO, float(z[1]), 0, TAU, 40, Color(col, 0.7), 2.0)
		draw_set_transform(Vector2.ZERO)


# ================================================================ a creature drawn from snapshots
class Puppet extends Node2D:
	var sprite: Sprite2D
	var mount: Sprite2D
	var hp := 1.0
	var max_hp := 1.0
	var label := ""
	var team := ""
	var lvl := 0
	var state := ""
	var hidden_bar := false
	var is_player := false
	var _target := Vector2.ZERO
	var _path := ""

	func _init() -> void:
		mount = Sprite2D.new()
		mount.hframes = 3
		mount.vframes = 4
		mount.visible = false
		add_child(mount)
		sprite = Sprite2D.new()
		sprite.hframes = 3
		sprite.vframes = 4
		add_child(sprite)

	func apply(e: Array) -> void:
		_target = e[2]
		var path: String = ("res://assets/creatures/%s.png" % e[1]) if e[1] != "" else ""
		if path != "" and path != _path:
			_path = path
			sprite.texture = load(_path)
		sprite.frame = e[3]
		sprite.scale = Vector2(e[4], e[4])
		sprite.offset = Vector2(0, e[5])
		sprite.modulate = Color.hex(e[6])
		hp = e[7]
		max_hp = maxf(1.0, e[8])
		label = e[9]
		lvl = e[10]
		team = e[11]
		hidden_bar = e[12]
		visible = not e[13]
		state = e[16]
		is_player = e.size() > 17 and bool(e[17])
		if e[14] != "":
			mount.visible = true
			var mpath := "res://assets/creatures/%s.png" % e[14]
			if mount.texture == null or mount.texture.resource_path != mpath:
				mount.texture = load(mpath)
				var k := 2.0 if e[14] == "dragon" else 1.45
				mount.scale = Vector2(k, k)
				mount.offset = Vector2(0, 4.0 / k - 16.0)
			mount.frame = e[15]
		else:
			mount.visible = false
		queue_redraw()

	func _process(delta: float) -> void:
		if position.distance_to(_target) > 200.0:
			position = _target
		else:
			position = position.lerp(_target, minf(1.0, delta * 18.0))

	func _draw() -> void:
		if hidden_bar or not visible:
			return
		var y := 4.0 - 30.0 * sprite.scale.x - 6.0
		var k := hp / max_hp
		var col := Color(0.2, 0.85, 0.2) if k > 0.6 else (Color(0.95, 0.8, 0.2) if k > 0.3 else Color(0.95, 0.2, 0.2))
		var mine := Game.player.team if Game.player else "raider"
		var ally := is_player and team == mine
		if ally:
			col = Color(0.35, 0.7, 1.0)   # a teammate
		elif team != mine and (team == "player" or is_player):
			col = Color(1.0, 0.35, 0.3)   # an enemy player
		draw_rect(Rect2(-14, y, 28, 5), Color(0, 0, 0, 0.85))
		draw_rect(Rect2(-13, y + 1, 26 * k, 3), col)
		var f := ThemeDB.fallback_font
		var t := ("%s  %d" % [label, lvl]) if lvl > 0 else label
		if ally:
			t = "%s  %d" % [label, lvl]
		elif is_player and team == "player":
			t = "Defender  %d" % lvl
		elif is_player:
			t = "%s  %d" % [label if label != "" else "Raider", lvl]
		elif team == "player" and mine != "player":
			t = "Defender  %d" % lvl
		draw_string_outline(f, Vector2(-60, y - 2), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, 3, Color(0, 0, 0, 0.9))
		draw_string(f, Vector2(-60, y - 2), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(1, 1, 1))
		if state == "alert":
			draw_string(f, Vector2(-10, y - 12), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color(1, 0.9, 0.3))
