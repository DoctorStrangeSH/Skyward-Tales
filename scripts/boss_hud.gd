extends Control

## A single focus target for an encounter. Keep it through camera shakes
## and summons, then release it on a defeat, retreat or region change.
const Arts := preload("res://scripts/foe_arts.gd")
const Beasts := preload("res://scripts/beast_atlas.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const WIDTH := 256.0
const HEIGHT := 36.0
const SCREEN := Rect2(-20, -32, 680, 424)
const PORTRAIT := Vector2(20, 18)

var target: SlimeEnemy:
	set(next):
		if is_instance_valid(target) and is_instance_valid(target.combat_feedback):
			target.combat_feedback.on_ribbon = false
		target = next
		if is_instance_valid(target):
			target.combat_feedback.on_ribbon = true
var attack_title := ""
var _windup := 0.0
var _face: Texture2D
var _title := ""
var _kind := ""
var _scan := 0.0
var _age := 0.0
var _hp := 0
var _max_hp := 1
var _trace := 0.0
var _state := ""

func _ready() -> void:
	size = Vector2(WIDTH, HEIGHT)
	position = Vector2((640.0 - WIDTH) / 2.0, 7)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false

func _nearby(enemy: SlimeEnemy, hero: PlayerCharacter) -> bool:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy.health <= 0:
		return false
	if enemy.get_parent() != hero.get_parent() or not enemy.is_visible_in_tree():
		return false
	if enemy.brain_state == SlimeEnemy.BrainState.RETURN:
		return false
	var distance := hero.global_position.distance_to(enemy.global_position)
	var range_limit := enemy.give_up_radius if enemy == target else enemy.detection_radius
	if distance > range_limit:
		return false
	var area := SCREEN.grow(40) if enemy == target else SCREEN
	return area.has_point(enemy.get_global_transform_with_canvas().origin)

func _find(hero: PlayerCharacter) -> SlimeEnemy:
	var nearest: SlimeEnemy
	var best := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as SlimeEnemy
		if not _nearby(enemy, hero):
			continue
		if not (enemy.has_meta("legend") or Arts.Catalog.BOSSES.has(Arts.identify(enemy))):
			continue
		var distance := hero.global_position.distance_squared_to(enemy.global_position)
		if distance < best:
			nearest = enemy
			best = distance
	return nearest

func track(hero: PlayerCharacter, delta: float) -> void:
	if not is_instance_valid(hero) or hero.health <= 0:
		target = null
		visible = false
		return
	_scan -= delta
	if not is_instance_valid(target) or not _nearby(target, hero):
		target = null
		visible = false
		if _scan > 0.0:
			return
		_scan = 0.18
		target = _find(hero)
		if target == null:
			return
		_age = 0
		_trace = 0
		_hp = target.health
		_kind = Beasts.kind_of(target)
		_title = Beasts.name_of(target)
		_face = Beasts.portrait(_kind)
		queue_redraw()
	visible = true
	if _age < 1:
		_age = minf(1, _age + delta * 5.0)
		modulate.a = _age
		position.y = 7 - (1.0 - _age) * (1.0 - _age) * 10
	var attack := target.arts
	if attack != null and attack.phase == "windup":
		attack_title = Arts.title(attack.kind)
		_windup = clampf(attack.progress, 0, 1)
		queue_redraw()
	elif not attack_title.is_empty():
		attack_title = ""
		queue_redraw()
	var state := ""
	if target.invulnerable:
		state = "Щит"
	elif target.ward_hits > 0:
		state = "Оберег ×%d" % target.ward_hits
	elif target is GroveGuardian and target.enraged:
		state = "Ярость"
	if _hp != target.health or _max_hp != target.max_health or state != _state:
		if _hp > target.health:
			_trace = maxf(_trace, float(_hp) / _max_hp)
		_hp = target.health
		_max_hp = maxi(1, target.max_health)
		_state = state
		queue_redraw()
	if _trace > 0.0:
		_trace = move_toward(_trace, 0.0, delta * 0.6)
		if _trace <= float(_hp) / _max_hp:
			_trace = 0
		queue_redraw()

func _draw() -> void:
	Trim.frame(self, Rect2(16, 0, size.x - 16, size.y))
	draw_circle(PORTRAIT, 16, Color("53213d"), true, -1.0, true)
	draw_circle(PORTRAIT, 13, Color("361432"), true, -1.0, true)
	draw_texture_rect(UiStyle.Gilded.texture("halo"), Rect2(PORTRAIT - Vector2(20, 20), Vector2(40, 40)), false)
	draw_texture_rect(_face if _face != null else Trim.art("bestiary"), Rect2(PORTRAIT - Vector2(16, 16), Vector2(32, 32)), false)
	var ratio := clampf(float(_hp) / _max_hp, 0, 1)
	var state := _state if not _state.is_empty() else "%d%%" % ceili(ratio * 100)
	var highlight := Color("ff937e") if state == "Ярость" else Trim.TEAL if not _state.is_empty() else UiStyle.TITLE
	draw_string(Trim.FONT, Vector2(0, 14), state, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 10, 11, highlight)
	var available := WIDTH - 56 - Trim.FONT.get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var font := UiStyle.DISPLAY_FONT
	var font_size := 13
	while font_size > 9 and font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		font_size -= 1
	draw_string(font, Vector2(41, 14), _title, HORIZONTAL_ALIGNMENT_LEFT, available, font_size, Trim.TEXT)
	var meter := Rect2(42, 19, WIDTH - 54, 9)
	Trim.meter(self, meter, ratio, "health", _trace)
	var count := "%d / %d" % [_hp, _max_hp]
	var at := meter.position + Vector2(0, 8)
	draw_string_outline(Trim.FONT, at, count, HORIZONTAL_ALIGNMENT_CENTER, meter.size.x, 10, 2, Trim.INK)
	draw_string(Trim.FONT, at, count, HORIZONTAL_ALIGNMENT_CENTER, meter.size.x, 10, Color.WHITE)

	if not attack_title.is_empty():
		_draw_windup()

func _draw_windup() -> void:
	var text_width := Trim.FONT.get_string_size(attack_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var span := clampf(text_width + 36, 116, WIDTH - 20)
	var at := Vector2((WIDTH - span) * 0.5, HEIGHT - 1)
	var right := at + Vector2(span, 0)
	var ribbon := PackedVector2Array([at, right, right + Vector2(-9, 16), at + Vector2(9, 16), at])
	draw_colored_polygon(ribbon, Color("411728f5"))
	draw_polyline(ribbon, Color("f5b477"), 0.8, true)
	draw_string(Trim.FONT, at + Vector2(0, 11), attack_title, HORIZONTAL_ALIGNMENT_CENTER, span, 11, Color("fff3d3"))
	var start := at + Vector2(10, 14)
	var end := start + Vector2((span - 20) * _windup, 0)
	draw_line(start, end, Color("ff9849"), 1.8)
	draw_circle(end, 1.5, Color("fffabe"), true, -1.0, true)
