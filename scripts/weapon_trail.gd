extends Node2D

## A short tapered ribbon at the contact point of a weapon. The outer
## edge sweeps in the same direction as the actor's current slash.
const Pixels := preload("res://scripts/combat_pixels.gd")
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
	global_position = at if _wave else at + Vector2.UP * 11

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
	if is_zero_approx(_arc):
		var direction := Vector2.from_angle(_angle)
		var start := _radius * (0.17 + 0.49 * age)
		var steps := ceili(_radius - start)
		for i in steps:
			var t := float(i) / steps
			var point := direction * lerpf(start, _radius, t)
			_streak(point, direction.orthogonal(), t, age, light)
		_flash(direction * _radius, light)
		return
	var sweep := _arc * (0.66 + 0.34 * sin(minf(1.0, age / 0.36) * PI / 2.0))
	var from := _angle - _arc * 0.5 + age * _arc * 0.36
	var to := _angle - _arc * 0.5 + sweep
	var segments := maxi(2, ceili(absf(to - from) * _radius))
	for i in segments:
		var t := float(i) / segments
		var ray := Vector2.from_angle(lerpf(from, to, t))
		var reach := _radius * (0.76 + 0.24 * sin(t * PI * 0.66) + age * 0.08)
		_streak(ray * reach, -ray, t, age, light)
		if i == segments - 1:
			_flash(ray * reach, light)

## A pearl edge, a coloured silk wake and a shorter broken strand. World
## pixel spacing keeps the blade's edge sharp on both thrusts and spins.
func _streak(point: Vector2, normal: Vector2, t: float, age: float, light: float) -> void:
	var swell := sin(PI * pow(t, 1.55))
	var width := (0.65 + 1.15 * _thickness * swell) * (1.0 - age * 0.53)
	var alpha := light * smoothstep(0.0, 0.32, t)
	var inside := point + normal * width
	Pixels.glow(self, inside, width * 4.8, Color(_tint, 0.48 * alpha))
	draw_rect(Rect2((inside - Vector2.ONE * (width * 0.65)).round(), Vector2.ONE * maxf(1.0, width * 1.3)), Color(_tint, alpha * 0.86))
	if t > 0.15:
		draw_rect(Rect2(point.round(), Vector2.ONE * (1.0 + swell * 0.62)), Color(PEARL, alpha))
	var ripple := sin(t * 21 - age * 7.0)
	if ripple > -0.5 and t < 0.91:
		var strand := point + normal * (width * 2.0 + 1.0 + ripple + age * 2.0)
		draw_rect(Rect2(strand.round(), Vector2.ONE), Color(_tint.lightened(0.25), 0.74 * alpha))
	if fposmod(t * 9.0, 1.0) < 0.045:
		var spark := point - normal * (2.0 + age * 7.0) * ripple
		Pixels.stamp(self, "star" if _tint == GOLD else "sky", spark, 0.65, alpha)

func _flash(at: Vector2, light: float) -> void:
	Pixels.glow(self, at, 21, Color(_tint, light))
	Pixels.stamp(self, "star" if _tint == GOLD else "sky", at, 1.34, light)

func _draw_wave(age: float, light: float) -> void:
	var radius := _radius * (1.0 - 0.8 * pow(1.0 - age, 3.0))
	var count := maxi(9, ceili(TAU * radius / 12))
	for i in count:
		var ray := Vector2.from_angle(TAU * i / count + 0.31 * age)
		var drift := cos(i * 5.2 + age * 3)
		var at := ray * (radius + drift * 2.0)
		Pixels.glow(self, at, 19.0, Color(_tint, light * _tint.a))
		var chip := "wind" if i % 3 else "sky"
		Pixels.stamp(self, chip, at, 0.93 + 0.24 * drift, light, ray.x < 0)
		Pixels.stamp(self, "sky", at - ray * (5.0 + age * 11) + Vector2.UP * drift * 3.0, 0.45, light * 0.73)
