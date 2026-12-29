extends Node2D

## A few swifts ride the updrafts just below the rim. Draw at most the flock
## beside the camera. The distant birds flap in short bursts between glides.
var size: Vector2
var _time := 0.0
var _view := Rect2()

func _process(delta: float) -> void:
	_time += delta
	var viewport := get_viewport()
	_view = viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	if not Rect2(Vector2.ZERO, size).encloses(_view):
		queue_redraw()

func _draw() -> void:
	for side in [-1, 1]:
		var edge_x := 0.0 if side < 0 else size.x
		var distance := fposmod(_time * 16.0 + (905.0 if side < 0 else 1010.0), size.y + 250.0)
		var center := Vector2(edge_x + side * (149.0 + 62.0 * sin(distance * 0.022)), size.y + 145.0 - distance)
		if not _view.grow(72.0).has_point(center):
			continue
		for i in 4:
			var t := _time + i * 0.35
			var at := center + Vector2(18 * i - 27, absf(1.0 - i) * 11.0 + sin(t * 1.8) * 5.0)
			var flap := sin(t * 14.0) * smoothstep(-0.2, 0.6, sin(t * 1.76))
			var span := 4.7 - 0.5 * absf(flap)
			var tip := -1.0 - 2.8 * flap
			draw_set_transform(at, 0.26 * cos(distance * 0.022) * side, Vector2.ONE)
			var wings := PackedVector2Array([Vector2(-span, tip), Vector2(-2, -1), Vector2(0, 0.7), Vector2(2, -1), Vector2(span, tip)])
			draw_polyline(wings, Color(0.13, 0.19, 0.32, 0.82), 1.0, true)
			draw_line(Vector2(0, -0.5), Vector2(0, 1.6), Color(0.12, 0.17, 0.28, 0.85), 1.4, true)
