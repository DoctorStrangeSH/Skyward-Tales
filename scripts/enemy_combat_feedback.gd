extends Node2D
class_name EnemyCombatFeedback

## Top of the health bar relative to the enemy; tall enemies move it up.
var bar_y: float = -28.0

const INK := Color("20152c")
const Marks := preload("res://scripts/foe_marks.gd")
const Pixels := preload("res://scripts/combat_pixels.gd")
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
## Ground cinders mark the full swept reach of a lunge.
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
	if burning or chilled or shocked or blinded or warning:
		_spark_clock += delta
		queue_redraw()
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
		Marks.dash(self, telegraph_direction, telegraph_length, _danger_radius, _windup)
	if warning:
		for side: int in [-1, 1]:
			var at := Vector2(side * (13 if elite else 10), -1.0 - 2.0 * sin(_spark_clock * 14.0))
			Pixels.glow(self, at, 13, Color("f95523c8"))
			Pixels.stamp(self, "ember", at, 0.91)

func _draw_health() -> void:
	var base := Color("e3751e") if elite else Color("c72936")
	var top := Color("ffe189") if elite else Color("ff8c77")
	Pixels.bar(self, Vector2(0, roundf(bar_y) + 3), 24.0 if elite else 18.0, float(health) / max_health, base, top, _previous_hp)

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
		var frame := int(_spark_clock * 13.0) % 2
		Pixels.glow(self, Vector2(-7, -7), 16, Color("ff711ca8"))
		Pixels.stamp(self, "fire" if frame else "flicker", Vector2(-7, -8), 0.79)
		Pixels.stamp(self, "fire" if not frame else "flicker", Vector2(6, -6), 0.54)
	if chilled:
		for i in range(-1, 2):
			Pixels.stamp(self, "echo", Vector2(i * 6, 1 - abs(i) * 2), 0.83, 0.93, i < 0)
		Pixels.stamp(self, "sky", Vector2(-4, -2), 0.78, 0.55 + 0.44 * sin(_spark_clock * 7.0))
	if shocked:
		for i in 2:
			var a := _spark_clock * 7.0 + PI * i
			var at := Vector2(cos(a) * 8.0, -8.0 + sin(a) * 6.0)
			Pixels.glow(self, at, 12, Color("c598ffdc"))
			Pixels.stamp(self, "spark", at, 0.83, 0.95, i == 1)
	if blinded:
		for i in 3:
			var angle := _spark_clock * 4.0 + i * TAU / 3.0
			Pixels.stamp(self, "star", Vector2(cos(angle) * 6.0, row - 5 + sin(angle) * 2), 0.68)
		row -= 11.0
	if reaction_time > 0.0:
		var rise := (0.8 - reaction_time) * 12.0
		_caption(reaction_name, row - 12.0 - rise, Color(Color("b2f6ff"), minf(1.0, reaction_time * 4.0)))
	if damage_timer > 0.0:
		var drift := (0.72 - damage_timer) * 12.0
		_caption(str(damage_amount), row - drift, Color(EMBER, minf(1.0, damage_timer * 4.0)))
