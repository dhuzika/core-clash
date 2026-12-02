class_name Effect
extends Node2D
## Short-lived visuals drawn in code: bursts, rings, telegraph circles,
## click markers. Use the static helpers.

var kind := "burst"
var color := Color.WHITE
var radius := 20.0
var duration := 0.3
var dir := Vector2.RIGHT
var angle := 60.0
var length := 100.0
var _t := 0.0


static func _spawn(pos: Vector2, k: String, col: Color, r: float, dur: float, z: int = 22) -> Effect:
	var e := Effect.new()
	e.kind = k
	e.color = col
	e.radius = r
	e.duration = dur
	e.position = pos
	e.z_index = z
	Game.world.overlay.add_child(e)
	return e


static func _share(ev: Array) -> void:
	## 1v1 host: effects are also shown on the raider's screen.
	if Game.net and Game.net.is_host:
		Game.net.queue_fx(ev)


static func burst(pos: Vector2, col: Color, r: float) -> Effect:
	_share(["burst", pos, col, r])
	return _spawn(pos, "burst", col, r, 0.25)


static func ring(pos: Vector2, col: Color, r: float, dur: float = 0.3) -> Effect:
	_share(["ring", pos, col, r, dur])
	return _spawn(pos, "ring", col, r, dur)


static func telegraph(pos: Vector2, col: Color, r: float, dur: float) -> Effect:
	## A circle that fills up until the hit lands.
	_share(["telegraph", pos, col, r, dur])
	return _spawn(pos, "telegraph", col, r, dur, -1)


static func arc(pos: Vector2, d: Vector2, r: float, half_deg: float, col: Color) -> Effect:
	_share(["arc", pos, d, r, half_deg, col])
	var e := _spawn(pos, "arc", col, r, 0.22)
	e.dir = d
	e.angle = half_deg
	return e


static func lane(pos: Vector2, d: Vector2, len: float, w: float, col: Color) -> Effect:
	_share(["lane", pos, d, len, w, col])
	var e := _spawn(pos, "lane", col, w, 0.25)
	e.dir = d
	e.length = len
	return e


static func click_marker(pos: Vector2, attack: bool) -> Effect:
	return _spawn(pos, "click", Color(1, 0.3, 0.3) if attack else Color(0.4, 1, 0.5), 10.0, 0.35)


func _process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / duration
	match kind:
		"burst":
			draw_circle(Vector2.ZERO, radius * (0.4 + k * 0.6), Color(color, 0.7 * (1.0 - k)))
			draw_circle(Vector2.ZERO, radius * 0.4 * (1.0 - k), Color(1, 1, 1, 0.8 * (1.0 - k)))
		"ring":
			draw_arc(Vector2.ZERO, radius * (0.6 + k * 0.4), 0, TAU, 40, Color(color, 1.0 - k), 4.0)
			draw_circle(Vector2.ZERO, radius * (0.6 + k * 0.4), Color(color, 0.18 * (1.0 - k)))
		"telegraph":
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.75))  # flattened = feels like the ground
			draw_circle(Vector2.ZERO, radius, Color(color, 0.15))
			draw_circle(Vector2.ZERO, radius * k, Color(color, 0.25))
			draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(color, 0.9), 2.0)
		"arc":
			if angle >= 179.0 or radius <= 0.5:   # a full swing: a ring (a polygon that wide can't be drawn)
				draw_circle(Vector2.ZERO, maxf(radius, 1.0) * (0.7 + k * 0.3), Color(color, 0.35 * (1.0 - k)))
				return
			var pts := PackedVector2Array([Vector2.ZERO])
			var half := deg_to_rad(angle)
			for i in 13:
				var a := dir.angle() - half + 2.0 * half * i / 12.0
				pts.append(Vector2(cos(a), sin(a)) * radius * (0.7 + k * 0.3))
			draw_colored_polygon(pts, Color(color, 0.45 * (1.0 - k)))
			pts.remove_at(0)
			draw_polyline(pts, Color(1, 1, 1, 0.8 * (1.0 - k)), 2.0)
		"lane":
			var n := dir.orthogonal() * radius * 0.5
			var l := dir * length * minf(1.0, k * 2.5)
			draw_colored_polygon(PackedVector2Array([n, n + l, -n + l, -n]), Color(color, 0.5 * (1.0 - k)))
		"click":
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.6))
			draw_arc(Vector2.ZERO, radius * (1.0 - k * 0.6), 0, TAU, 20, Color(color, 1.0 - k), 2.0)
