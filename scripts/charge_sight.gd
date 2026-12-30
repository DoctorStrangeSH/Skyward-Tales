extends Node2D

## A world-space sight at the hero's feet. The filling bar, shrinking
## gold marker and on-release bonus all use the same weapon clock.
const INK := Color("201934")
const SKY := Color("74edff")
const GOLD := Color("ffcb58")
const PEARL := Color("fff7ce")
const LABEL_Y := -48.0
const Pixels := preload("res://scripts/combat_pixels.gd")

var _progress := 0.0
var _gold_left := 0.0
var _counter := 0.0
var _aim := Vector2.ZERO
var _reach := 0.0

func _ready() -> void:
	z_index = 32
	visible = false

func show_state(progress: float, gold_left: float, counter: float, aim: Vector2, reach: float) -> void:
	_progress = progress
	_gold_left = gold_left
	_counter = counter
	_aim = aim
	_reach = reach
	visible = true
	queue_redraw()

func _draw() -> void:
	var precise := _gold_left > 0.0
	var ink := GOLD if precise or _counter > 0.0 else SKY
	if _progress > 0.0:
		if _aim != Vector2.ZERO:
			_draw_aim(ink)
		else:
			_draw_range(ink)
	var label := ""
	if _counter > 0.0:
		label = "Контрудар"
	elif precise:
		label = "Отпускай!"
	elif _progress >= 1.0:
		label = "Готово"
	if not label.is_empty():
		var font := UiFont.font()
		var size := UiFont.px(9)
		var origin := Vector2(-roundf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0), LABEL_Y)
		draw_string_outline(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, INK)
		draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	# The window counts down, changing both shape and colour at its end.
	var value := _counter if _counter > 0.0 else (_gold_left if precise else _progress)
	Pixels.bar(self, Vector2(0, LABEL_Y + 5), 30.0, value, ink.darkened(0.25), PEARL if precise else ink)
	if precise:
		Pixels.stamp(self, "star", Vector2(30 * value - 15, LABEL_Y + 5))

func _mote(at: Vector2, ink: Color, bright: bool) -> void:
	Pixels.glow(self, at, 14.0 if bright else 8.0, Color(ink, 0.64))
	if bright:
		Pixels.stamp(self, "star" if ink == GOLD else "sky", at, 1.15)
	else:
		draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(2, 2)), Color(INK, 0.76))
		draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(1.6, 1.4)), ink)

func _draw_range(ink: Color) -> void:
	for i in 4:
		var middle := i * PI * 0.5
		var length := _progress * PI * 0.21
		_mote(Vector2.from_angle(middle) * _reach, ink, true)
		var count := roundi(_reach * length / 8.0)
		for j in count:
			var offset := length * (j + 1) / count
			for side: int in [-1, 1]:
				_mote(Vector2.from_angle(middle + offset * side) * _reach, ink, false)

func _draw_aim(ink: Color) -> void:
	var start := _aim * 19.0 + Vector2.UP * 11.0
	var tip := _aim * _reach + Vector2.UP * 11.0
	var count := maxi(2, roundi(start.distance_to(tip) / 10.0))
	for i in count:
		var t := float(i) / count
		_mote(start.lerp(tip, t), ink, i == floori(_progress * count))
	_mote(tip, ink, true)
	# Converging sparks preserve the original spread cue without a laser.
	var spread := lerpf(8.0, 3.6, _progress)
	for side: int in [-1, 1]:
		_mote(tip + _aim.orthogonal() * side * spread, ink, false)
