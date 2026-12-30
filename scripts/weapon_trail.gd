extends Node2D

## A short tapered ribbon at the contact point of a weapon. The outer
## edge sweeps in the same direction as the actor's current slash.
const SKY := Color("53ceff")
const GOLD := Color("ffbd39")
const PEARL := Color("fff8d5")
var _tint := SKY
var _radius := 0.0
var _arc := 0.0
var _angle := 0.0
var _age := 0.0
var _duration := 0.21
var _thickness := 1.0
var _wave := false

func play(parent: Node2D, at: Vector2, aim: Vector2, extent: float,
		degrees: float, tint: Color, strength: float = 1.0) -> void:
	_tint = tint
	_angle = aim.angle()
	_radius = extent
	_arc = deg_to_rad(degrees)
	_thickness = strength
	_duration = 0.32 if absf(degrees) >= 360.0 else 0.21
	z_index = 23
	add_to_group("region_actor")
	parent.add_child(self)
	global_position = at if _wave else at + Vector2.UP * 8

func play_wave(parent: Node2D, at: Vector2, radius: float, color: Color) -> void:
	_wave = true
	play(parent, at, Vector2.RIGHT, radius, 0, color)
	_duration = 0.38

func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var age := _age / _duration
	var light := 1.0 - smoothstep(0.20, 1.0, age)
	if _wave:
		_draw_wave(age, light)
		return
	var extent := _radius * (0.90 + 0.18 * age)
	if is_zero_approx(_arc):
		var direction := Vector2.from_angle(_angle)
		var normal := direction.orthogonal()
		var tip := direction * _radius
		var start := tip * (0.15 + 0.55 * age)
		var middle := start.lerp(tip, 0.65)
		for layer: float in [2.4, 1.2, 0.52]:
			var width := normal * (layer * _thickness * (1.0 - age))
			var color := Color(PEARL, light) if layer < 1.0 else Color(_tint, light / layer)
			draw_colored_polygon(PackedVector2Array([start, middle + width, tip, middle - width]), color)
		_flash(tip, light)
		return
	var sweep := _arc * (0.75 + 0.25 * sin(minf(1.0, age / 0.36) * PI / 2.0))
	var from := _angle - _arc * 0.5 + age * _arc * 0.28
	var to := _angle - _arc * 0.5 + sweep
	var segments := 60 if absf(_arc) > PI else 24
	var edge := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in segments + 1:
		var t := float(i) / segments
		var direction := Vector2.from_angle(lerpf(from, to, t))
		var thickness := (0.35 + sin(t * PI) * 4.0) * _thickness * (1.0 - age * 0.86)
		var outer := direction * extent
		var inset := direction * (extent - thickness)
		if i > 0:
			draw_colored_polygon(PackedVector2Array([edge[i - 1], outer, inset, inner[i - 1]]), Color(_tint, light * (0.36 + t * 0.5)))
		edge.append(outer)
		inner.append(inset)
	draw_polyline(edge, Color(_tint, 0.23 * light), 5.0, true)
	draw_polyline(edge, Color(PEARL, light), 1.45, true)
	draw_polyline(inner, Color(_tint.lightened(0.43), 0.67 * light), 0.68, true)
	_flash(edge[segments - 2], light)

func _flash(at: Vector2, light: float) -> void:
	for i in 3:
		var ray := Vector2.from_angle(i * PI / 3.0 + _age) * (4.8 if i == 0 else 3.7)
		draw_line(at - ray * light, at + ray * light, Color(PEARL, light), 1.25, true)

func _draw_wave(age: float, light: float) -> void:
	var radius := _radius * (1.0 - 0.8 * pow(1.0 - age, 3.0))
	var rim := Color(_tint, light * _tint.a)
	draw_circle(Vector2.ZERO, radius, Color(rim, light * 0.09))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(rim, light * 0.3), 5.5, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, rim, 1.8, true)
	for i in 8:
		var angle := TAU * i / 8.0
		draw_arc(Vector2.ZERO, radius * 0.84, angle - 0.28, angle + 0.28, 8, Color(PEARL, light * 0.82), 1.0, true)
		var ray := Vector2.from_angle(angle)
		var peak := ray * (radius + light * 3.0)
		var side := ray.orthogonal() * (1.0 + 1.5 * light)
		var base := ray * (radius - 2.0)
		draw_colored_polygon(PackedVector2Array([peak, base - side, base - ray * 4.0, base + side]), Color(PEARL, light))
