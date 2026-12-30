extends Control
class_name HudVitals

## Level, purse and vitals. XP and unspent points live on ActionBar.
const Trim := preload("res://scripts/hud_trim.gd")
const Calling := preload("res://scripts/calling.gd")
const WIDTH := 155
const HEIGHT := 39
const BADGE := Vector2(18, 19.5)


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
## The dialogue panel reuses this portrait, the HUD only shows the level.
var portrait: AtlasTexture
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
	tooltip_text = "%s  ·  %s  ·  ур. %d\nЗолото  %d\nОткрыть снаряжение и навыки  [I]" % [_name, Calling.title(_calling), level, gold]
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
	draw_texture_rect(UiStyle.Gilded.texture("halo"), Rect2(BADGE - Vector2(14, 14), Vector2(28, 28)), false)
	if _hover:
		draw_arc(BADGE, 12, 0, TAU, 48, UiStyle.TITLE, 0.9, true)
	var height := 13 if level < 10 else 11 if level < 100 else 9
	Trim.counter(self, BADGE + Vector2(-12, height * 0.36), 24, str(level), height, UiStyle.TITLE, HORIZONTAL_ALIGNMENT_CENTER)
	# Keep short balances under a single coin. Six-digit saves fit as well.
	var amount := str(gold)
	var width := ThemeDB.fallback_font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var coin_x := minf(129, WIDTH - 6 - width * 0.5)
	var bar_width := minf(86, coin_x - maxf(5, width * 0.5) - 39)
	draw_texture_rect(UiStyle.Gilded.texture("coin"), Rect2(coin_x - 5, 6.5, 10, 10), false)
	Trim.counter(self, Vector2(coin_x - width * 0.5, 30), -1, amount, 9, UiStyle.TITLE)
	_bar(6, bar_width, float(health) / max_health, "%d/%d" % [health, max_health], "health", _trail)
	_bar(21, bar_width, float(mana) / max_mana, "%d/%d" % [mana, max_mana], "mana")

func _bar(y: int, width: float, ratio: float, caption: String, kind: String, trail: float = 0.0) -> void:
	Trim.meter(self, Rect2(35, y, width, 10), ratio, kind, trail)
	Trim.counter(self, Vector2(40, y + 8.5), width - 5, caption, 10)
