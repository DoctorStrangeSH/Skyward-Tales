extends Node2D

## Contact marks and wind streaks stay where the boots touched the ground.
## They use world coordinates so neither the camera nor a turn drags them.
const DUST := Color("ffe0ab")
const PUFF_LIFE := 0.26
var visual: DirectionalSprite
var _steps: Array[Vector2] = []
var _birth := PackedFloat32Array()
var _path: Array[Vector2] = []
var _times := PackedFloat32Array()
var _last := Vector2.ZERO
var _swing := false
var _rolling := false
var _time := 0.0
var _tint := Color.WHITE

func _init(actor: DirectionalSprite) -> void:
	visual = actor
	process_priority = 1
	texture_filter = TEXTURE_FILTER_LINEAR

func _process(delta: float) -> void:
	_time += delta
	if not visual.visible or visual.attire == null or global_position.distance_to(_last) > 76.0:
		_steps.clear()
		_birth.clear()
		_path.clear()
		_times.clear()
		_last = global_position
		queue_redraw()
		return
	var motion := visual.attire.rig
	var rolling := motion.action == "roll"
	var swing := motion.gait < 0.5
	var moving := global_position.distance_squared_to(_last) > 0.01
	if moving and (rolling or motion.speed >= 130.0 and visual.is_moving):
		_tint = visual.attire.LIGHT[visual.attire._style]
		_path.append(global_position + Vector2.UP * (15.0 if rolling else 8.0))
		_times.append(_time)
	if _rolling != rolling or (moving and not rolling and swing != _swing and motion.drive > 0.4):
		var side := motion.facing.orthogonal() * (3.0 if swing else -3.0)
		_steps.append(global_position + side - motion.facing * 2.0)
		_birth.append(_time)
	_swing = swing
	_rolling = rolling
	_last = global_position
	if _birth.is_empty() and _times.is_empty():
		return
	while not _birth.is_empty() and _time - _birth[0] > PUFF_LIFE:
		_birth.remove_at(0)
		_steps.pop_front()
	while not _times.is_empty() and _time - _times[0] > 0.12:
		_times.remove_at(0)
		_path.pop_front()
	queue_redraw()

func _draw() -> void:
	for i in _steps.size():
		var age := (_time - _birth[i]) / PUFF_LIFE
		var point := to_local(_steps[i])
		for j in 3:
			var drift := Vector2((j - 1) * 5, -4.5 + absf(j - 1) * 2) * age
			var radius := Vector2.ONE * (2.1 + age * 2.4)
			draw_texture_rect(GroundShadows.blob(), Rect2(point + drift - radius, radius * 2), false, Color(DUST, 0.42 * (1.0 - age)))
	for i in range(1, _path.size()):
		var end := to_local(_path[i])
		var start := to_local(_path[i - 1])
		var normal := (end - start).normalized().orthogonal()
		var fade := 1.0 - smoothstep(0, 0.12, _time - _times[i])
		var color := Color(_tint, fade * (0.8 if _rolling else 0.38))
		for side in [-1, 1]:
			var offset: Vector2 = normal * side * (3.0 + fade * 4.0)
			draw_line(start + offset, end + offset, color, 0.6 + fade * 1.1, true)
