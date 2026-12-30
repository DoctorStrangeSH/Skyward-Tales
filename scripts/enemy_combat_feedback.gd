extends Node2D
class_name EnemyCombatFeedback

## Top of the health bar relative to the enemy; tall enemies move it up.
var bar_y: float = -28.0

const INK := Color("20152c")
const HOT := Color("ff533c")
const EMBER := Color("fff4b1")
var actor: Sprite2D
var _hint: Sprite2D
var _previous_hp := 1.0
var _chip_delay := 0.0
var max_health: int = 1
var health: int = 1
var damage_amount: int = 0
var damage_timer: float = 0.0
var warning: bool = false
var elite: bool = false
var on_ribbon := false:
	set(value):
		on_ribbon = value
		queue_redraw()
var burning: bool = false
var chilled: bool = false
var shocked: bool = false
var blinded: bool = false
var _spark_clock: float = 0.0
var reaction_name: String = ""
var reaction_time: float = 0.0
## Ground arrow showing where a lunge will go (empty when length is 0).
var telegraph_direction: Vector2 = Vector2.ZERO
var telegraph_length: float = 0.0
var _danger_radius := 0.0
var _windup := 0.0
## Elite modifier name drawn above the health bar.
var elite_name: String = ""
var elite_color: Color = Color(1.0, 0.7, 0.3)

func _ready() -> void:
	z_index = 30
	queue_redraw()

func set_health(current: int, maximum: int) -> void:
	var previous := health
	var unchanged_max := max_health == maximum
	max_health = maxi(1, maximum)
	health = clampi(current, 0, max_health)
	if unchanged_max and health < previous:
		_chip_delay = 0.16
	elif not unchanged_max or health > previous:
		_previous_hp = float(health) / max_health
		_chip_delay = 0.0
	queue_redraw()

func show_damage(amount: int) -> void:
	if not GameSettings.damage_numbers_enabled():
		return
	damage_amount = maxi(0, amount)
	damage_timer = 0.72
	queue_redraw()

func set_warning(enabled: bool) -> void:
	if warning == enabled:
		return
	warning = enabled
	queue_redraw()

func set_statuses(fire: bool, ice: bool, shock: bool = false, blind: bool = false) -> void:
	if shock or blind:
		_spark_clock += 0.1
		queue_redraw()
	if burning == fire and chilled == ice and shocked == shock and blinded == blind:
		return
	burning = fire
	chilled = ice
	shocked = shock
	blinded = blind
	queue_redraw()

func set_telegraph(direction: Vector2, length: float, hit_radius := 12.0) -> void:
	telegraph_direction = direction.normalized()
	telegraph_length = length
	_danger_radius = hit_radius
	_windup = 0.0
	queue_redraw()

## Animation and collision share the enemy's wind-up timer and slow factor.
func set_windup(ratio: float, length: float) -> void:
	_windup = clampf(ratio, 0.0, 1.0)
	telegraph_length = length
	queue_redraw()

func show_reaction(label: String) -> void:
	reaction_name = label
	reaction_time = 0.8
	queue_redraw()

## A second, translucent pass of the same sprite makes a foe readable under
## foliage during an attack. Joining it to the sprite preserves the pose,
## flash shader and scale, even while the lunge animation is stretching.
func _update_hint() -> void:
	if not warning and _chip_delay <= 0.0 and damage_timer <= 0.0:
		if _hint != null:
			_hint.hide()
		return
	if actor == null or actor.texture == null:
		return
	if _hint != null and _hint.get_parent() != actor:
		_hint.reparent(actor, false)
	if _hint == null:
		_hint = Sprite2D.new()
		_hint.z_index = 12
		_hint.modulate.a = 0.62
		_hint.use_parent_material = true
		actor.add_child(_hint)
	_hint.texture = actor.texture
	_hint.hframes = actor.hframes
	_hint.vframes = actor.vframes
	_hint.frame = actor.frame
	_hint.offset = actor.offset
	_hint.flip_h = actor.flip_h
	_hint.texture_filter = actor.texture_filter
	_hint.show()

func _process(delta: float) -> void:
	_update_hint()
	var fraction := float(health) / max_health
	if _chip_delay > 0.0:
		_chip_delay = maxf(0.0, _chip_delay - delta)
	elif _previous_hp > fraction:
		_previous_hp = move_toward(_previous_hp, fraction, 2.6 * delta)
		queue_redraw()
	if reaction_time > 0.0:
		reaction_time = maxf(0.0, reaction_time - delta)
		queue_redraw()
	if damage_timer > 0.0:
		damage_timer = maxf(0.0, damage_timer - delta)
		queue_redraw()

func _draw_danger() -> void:
	if telegraph_length > 0.0 and telegraph_direction != Vector2.ZERO:
		var tip := telegraph_direction * telegraph_length
		var side := telegraph_direction.orthogonal()
		var tint := HOT.lerp(EMBER, smoothstep(0.6, 1.0, _windup))
		# A translucent capsule matches the entire path of the hit circle.
		draw_line(Vector2.ZERO, tip, Color(HOT, 0.13 + _windup * 0.13), _danger_radius * 2.0)
		for edge: int in [-1, 1]:
			var offset := side * _danger_radius * edge
			draw_line(offset, tip + offset, Color(INK, 0.65), 2.0, true)
			draw_line(offset, tip + offset, Color(HOT, 0.90), 1.15, true)
			var centre := Vector2.ZERO if edge == -1 else tip
			var angle := telegraph_direction.angle() if edge == 1 else telegraph_direction.angle() + PI
			draw_arc(centre, _danger_radius, angle - PI / 2.0, angle + PI / 2.0, 18, Color(HOT, 0.90), 1.15, true)
		var count := maxi(1, roundi(telegraph_length / 14.0))
		for i in count:
			var at := tip * (float(i + 1) / count)
			var back := at - telegraph_direction * 5.0
			var chevron := PackedVector2Array([back + side * 4.0, at, back - side * 4.0])
			draw_polyline(chevron, Color(INK, 0.84), 3.0, true)
			draw_polyline(chevron, tint if _windup * count >= i else HOT, 1.6, true)
	if warning:
		var radius := 13.0 if elite else 10.0
		draw_arc(Vector2.ZERO, radius, 0, TAU, 28, INK, 3.0, true)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 28, HOT, 1.8, true)
		if _windup > 0.0:
			draw_arc(Vector2.ZERO, radius, -PI * 0.5, TAU * _windup - PI * 0.5, 28, EMBER, 2.0, true)

func _draw_health() -> void:
	var width := 32.0 if elite else 20.0
	var height := 4.0 if elite else 3.0
	var box := Rect2(-width * 0.5, bar_y + 2.0, width, height)
	draw_rect(box.grow(1.0), INK)
	draw_rect(box, Color("612f43"))
	var fraction := float(health) / max_health
	var bar := box
	bar.size.x = ceilf(width * _previous_hp)
	draw_rect(bar, Color("ffe198"))
	bar.size.x = ceilf(width * fraction)
	draw_rect(bar, Color("fc9839") if elite else Color("ed4149"))
	bar.size.y = 1.0
	draw_rect(bar, Color("ffda81") if elite else Color("ff9580"))
	if elite:
		for side: int in [-1, 1]:
			var at := Vector2(side * (width * 0.5 + 2), box.get_center().y)
			draw_circle(at, 2.8, INK)
			draw_circle(at, 1.75, Color("ffcb62"))

func _caption(text: String, y: float, color: Color) -> void:
	var font := UiFont.font()
	var size := UiFont.px(9)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(-roundf(width * 0.5), roundf(y))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(INK, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	_draw_danger()
	var row := bar_y - 3.0
	if not on_ribbon and not elite_name.is_empty():
		_caption(elite_name, row, elite_color)
		row -= 11.0
	if not on_ribbon and (elite or health < max_health):
		_draw_health()
	if burning:
		draw_circle(Vector2(-7, -11), 3.5, Color(1.0, 0.38, 0.1, 0.85))
		draw_circle(Vector2(4, -14), 2.5, Color(1.0, 0.8, 0.24, 0.86))
	if chilled:
		draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 20, Color(0.42, 0.85, 1.0, 0.9), 2.0)
	if shocked:
		# Little sparks crawling over the body.
		for i in 3:
			var a := _spark_clock * 2.0 + i * 2.1
			var p := Vector2(cos(a) * 8.0, -8.0 + sin(a * 1.3) * 6.0)
			draw_polyline(PackedVector2Array([p, p + Vector2(2, -3), p + Vector2(0, -4), p + Vector2(3, -7)]), Color(0.95, 0.85, 1.0, 0.95), 1.0)
	if blinded:
		draw_arc(Vector2(0, row - 5), 4.0, _spark_clock * 3.0, _spark_clock * 3.0 + PI * 1.5, 8, Color(0.9, 0.9, 0.95, 0.9), 1.2)
		row -= 11.0
	if reaction_time > 0.0:
		var rise := (0.8 - reaction_time) * 12.0
		_caption(reaction_name, row - 12.0 - rise, Color(Color("b2f6ff"), minf(1.0, reaction_time * 4.0)))
	if damage_timer > 0.0:
		var drift := (0.72 - damage_timer) * 12.0
		_caption(str(damage_amount), row - drift, Color(EMBER, minf(1.0, damage_timer * 4.0)))
