extends Node2D

## A world-space sight at the hero's feet. The filling bar, shrinking
## gold marker and on-release bonus all use the same weapon clock.
const INK := Color("201934")
const SKY := Color("74edff")
const GOLD := Color("ffcb58")
const PEARL := Color("fff7ce")
const LABEL_Y := -54.0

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

func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2.UP * radius, at + Vector2.RIGHT * radius, at + Vector2.DOWN * radius, at + Vector2.LEFT * radius,
	]), color)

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
	var centre := Vector2(0, LABEL_Y + 5.0)
	var span := 22.0
	draw_rect(Rect2(centre + Vector2(-span, -2.5), Vector2(span * 2.0, 5)), INK)
	draw_rect(Rect2(centre + Vector2(-span, -1.5), Vector2(span * 2.0, 3)), Color("494970"))
	draw_rect(Rect2(centre + Vector2(-span, -1.5), Vector2(span * 2.0 * value, 3)), ink)
	draw_line(centre - Vector2(span, 1), centre + Vector2((value * 2.0 - 1.0) * span, -1), Color(PEARL, 0.88), 0.7)
	for side: int in [-1, 1]:
		var edge := centre + Vector2(side * span, 0)
		_diamond(edge, 4, INK)
		_diamond(edge, 2.6, GOLD)
		_diamond(edge, 1.4, PEARL if precise else INK)

func _draw_range(ink: Color) -> void:
	# Leave the centre clear during the tell so the player can read enemy poses.
	for i in 4:
		var middle := i * PI * 0.5
		var length := _progress * PI * 0.22
		draw_arc(Vector2.ZERO, _reach, middle - length, middle + length, 18, Color(INK, 0.52), 2.2, true)
		draw_arc(Vector2.ZERO, _reach, middle - length, middle + length, 18, ink, 1.2, true)
		var at := Vector2.from_angle(middle) * _reach
		_diamond(at, 3.0, INK)
		_diamond(at, 2.1, ink)
		_diamond(at, 1.0, PEARL)

func _draw_aim(ink: Color) -> void:
	var normal := _aim.orthogonal()
	var start := _aim * 18.0 + Vector2.UP * 8.0
	var tip := _aim * _reach + Vector2.UP * 8.0
	var width := lerpf(5.5, 0.6, _progress)
	draw_line(start, tip, Color(INK, 0.55), 2.5, true)
	draw_dashed_line(start, tip, ink, 1.1, 5.0, true, true)
	for sign_: float in [-1, 1]:
		var edge := normal * sign_
		draw_line(start + edge * 1.5, tip + edge * width, Color(ink, 0.47), 0.8, true)
		var tick := tip + edge * (width + 3.5)
		draw_polyline(PackedVector2Array([tick - edge * 2.0 - _aim * 3.0, tick, tick - edge * 2.0 + _aim * 3.0]), ink, 1.3, true)
	_diamond(tip, 2.3, INK)
	_diamond(tip, 1.7, PEARL)
