extends Control
class_name HudVitals

## Portrait, purse and vitals. XP and unspent points live on ActionBar.
const Trim := preload("res://scripts/hud_trim.gd")
const Calling := preload("res://scripts/calling.gd")
const WIDTH := 156
const HEIGHT := 40
const BADGE := Vector2(21, 20)
const RADIUS := 17.0

signal hero_requested

var level: int = 1
var health: int = 100
var max_health: int = 100
var mana: int = 60
var max_mana: int = 60
var gold: int = 0
var _name := ""
var _trail := 0.0
var _calling := ""
var _gender := ""
var portrait: AtlasTexture
var _points := PackedVector2Array()
var _uv := PackedVector2Array()
var _hover := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	set_process(false)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		hero_requested.emit()

func set_values(player: PlayerCharacter) -> void:
	# Leave a short amber trace when taking a hit. Never animate the actual HP.
	if not _name.is_empty() and player.health < health and player.max_health == max_health:
		_trail = maxf(_trail, float(health) / max_health)
		set_process(true)
	level = player.level
	health = player.health
	max_health = maxi(1, player.max_health)
	mana = player.mana
	max_mana = maxi(1, player.max_mana)
	gold = player.gold
	_name = player.hero_name
	if portrait == null or _calling != player.calling or _gender != player.hero_gender:
		_calling = player.calling
		_gender = player.hero_gender
		portrait = Calling.portrait(_calling, _gender)
		# Cache the circular crop in atlas coordinates, zoomed in on the face.
		_points.clear()
		_uv.clear()
		for i in 48:
			var dir := Vector2.from_angle(TAU * i / 48)
			_points.append(BADGE + dir * RADIUS)
			var point := portrait.region.position + (Vector2(0.5, 0.44) + dir * 0.405) * portrait.region.size
			_uv.append(point / portrait.atlas.get_size())
	tooltip_text = "%s  ·  %s  ·  ур. %d\nОткрыть снаряжение и навыки  [I]" % [_name, Calling.title(_calling), level]
	queue_redraw()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_trail = move_toward(_trail, 0.0, delta * 0.6)
	if _trail <= float(health) / max_health:
		_trail = 0.0
		set_process(false)
	queue_redraw()

func _draw() -> void:
	Trim.frame(self, Rect2(Vector2.ZERO, size))
	_draw_portrait()
	# The purse takes only the space needed by the number, even above 9999.
	var font := Trim.FONT
	var amount := str(gold)
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var coin_x := WIDTH - 20 - width
	var hero := _name
	if font.get_string_size(hero, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > coin_x - 46:
		while hero.length() > 0 and font.get_string_size(hero + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > coin_x - 46:
			hero = hero.left(-1)
		hero += "…"
	draw_string(font, Vector2(43, 11), hero, HORIZONTAL_ALIGNMENT_LEFT, coin_x - 46, 11, Trim.TEXT)
	draw_texture_rect(Trim.art("coins"), Rect2(coin_x, 2, 12, 12), false)
	draw_string(font, Vector2(coin_x + 13, 11), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiStyle.TITLE)
	_bar(14, float(health) / max_health, "%d/%d" % [health, max_health], "health", _trail)
	_bar(26, float(mana) / max_mana, "%d/%d" % [mana, max_mana], "mana")

func _draw_portrait() -> void:
	if portrait != null:
		draw_polygon(_points, PackedColorArray([Color.WHITE]), _uv, portrait.atlas)
	draw_arc(BADGE, RADIUS, 0, TAU, 48, Trim.INK, 2.5, true)
	draw_arc(BADGE, RADIUS, 0, TAU, 48, Trim.TEAL if _hover else Trim.GOLD, 1.2, true)
	draw_arc(BADGE, RADIUS - 1, PI, TAU, 24, UiStyle.TITLE, 0.5, true)
	var at := BADGE + Vector2(12, 12)
	draw_circle(at, 8, Trim.INK, true, -1, true)
	draw_circle(at, 6.5, Color("11435e"), true, -1, true)
	draw_texture_rect(Trim.art("level_badge_rim"), Rect2(at - Vector2(8, 8), Vector2(16, 16)), false)
	draw_string(Trim.FONT, at + Vector2(-7, 3), str(level), HORIZONTAL_ALIGNMENT_CENTER, 14, 11 if level < 10 else 10, Color.WHITE)

func _bar(y: int, ratio: float, caption: String, kind: String, trail: float = 0.0) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var track := Rect2(51, y, 97, 9)
	draw_rect(track.grow(1), Color("866543"))
	draw_rect(track, Trim.INK)
	draw_rect(Rect2(track.position, Vector2(track.size.x * trail, 9)), Trim.GOLD)
	var fill := Color("d12e51") if kind == "health" else Color("246dd7")
	var strong := Rect2(track.position, Vector2(track.size.x * ratio, 9))
	draw_rect(strong, fill)
	draw_rect(Rect2(strong.position, Vector2(strong.size.x, 3)), Color(1, 1, 1, 0.24))
	draw_rect(Rect2(strong.position + Vector2(0, 6), Vector2(strong.size.x, 3)), Color(Trim.INK, 0.34))
	draw_texture_rect(Trim.art(kind), Rect2(41, y - 2, 13, 13), false)
	var at := track.position + Vector2(0, 8)
	draw_string_outline(Trim.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, 97, 10, 2, Trim.SHADE)
	draw_string(Trim.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, 97, 10, Color.WHITE)
