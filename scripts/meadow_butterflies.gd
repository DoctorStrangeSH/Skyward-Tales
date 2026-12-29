extends Node2D

## Each pair of flower beds is a short flight with a rest at either end.
## Only visitors near the camera are animated. Winter and night belong to
## the existing seasonal particles and fireflies.
var beds := PackedVector2Array()
var _time := 0.0
var _drift := PackedVector2Array()
var _visible_pairs := PackedInt32Array()

func _ready() -> void:
	_drift.resize(beds.size() / 2)
	z_index = 3

func _process(delta: float) -> void:
	var game := get_parent().get_parent() as SkywardGame
	if game == null or game.day_night == null or game.player == null:
		return
	visible = game.day_night.story_night < 0.25 and not game.day_night.night_here() and game.seasons.current() != "winter"
	if not visible:
		return
	_time += delta
	var hero := game.player.global_position
	_visible_pairs.clear()
	for i in _drift.size():
		var bed := beds[2 * i]
		if bed.distance_squared_to(hero) > 540.0 * 540.0:
			continue
		var distance := _flight(i) - hero
		var away := distance.normalized() * 22.0 if distance.length_squared() < 32.0 * 32.0 else Vector2.ZERO
		_drift[i] = _drift[i].move_toward(away, delta * (11.0 if away == Vector2.ZERO else 54.0))
		_visible_pairs.append(i)
	queue_redraw()

func _flight(index: int) -> Vector2:
	var phase := _time * (0.84 + 0.08 * (index % 3)) + index * 3.8
	var fraction := smoothstep(-0.88, 0.88, sin(phase))
	var at := beds[index * 2].lerp(beds[index * 2 + 1], fraction)
	var arc := 4.0 * fraction * (1.0 - fraction)
	return at + Vector2(cos(phase * 5.2) * 4.0 * arc, -7.0 - (12.0 + 5.0 * sin(phase * 7.0)) * arc)

func _draw() -> void:
	for i in _visible_pairs:
		var at := _flight(i) + _drift[i]
		var phase := _time * 18.0 + i * 0.9
		var spread := 0.28 + 0.72 * absf(sin(phase))
		var color := Color("ffbf30") if i % 3 != 1 else Color("57ceff")
		draw_set_transform(at, sin(phase * 0.22) * 0.48, Vector2(spread, 1))
		for side in [-1, 1]:
			var wing := PackedVector2Array([Vector2.ZERO, Vector2(side * 2, -3), Vector2(side * 4, -3),
				Vector2(side * 3, 0), Vector2(side * 2, 1.8), Vector2.ZERO])
			draw_colored_polygon(wing, color)
			draw_polyline(wing, Color(0.35, 0.14, 0.11, 0.78), 0.6, true)
			draw_line(Vector2(side, -0.5), Vector2(side * 2.8, -2.0), Color("fff7a8"), 1.0, true)
		draw_line(Vector2(0, -1.6), Vector2(0, 1.8), Color("423142"), 1.0)
