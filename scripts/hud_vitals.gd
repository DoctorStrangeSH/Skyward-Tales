extends Control
class_name HudVitals

## Level, purse and vitals. XP and unspent points live on ActionBar.
const Trim := preload("res://scripts/hud_trim.gd")
const WIDTH := 156
const HEIGHT := 40
const BADGE := Vector2(21, 20)

var level: int = 1
var health: int = 100
var max_health: int = 100
var mana: int = 60
var max_mana: int = 60
var gold: int = 0
var _name := ""
var _trail := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)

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
	var font := Trim.FONT
	Trim.frame(self, Rect2(Vector2.ZERO, size))
	_draw_level()
	_bar(3, float(health) / max_health, "%d/%d" % [health, max_health], "health", _trail)
	_bar(15, float(mana) / max_mana, "%d/%d" % [mana, max_mana], "mana")
	# The purse takes only the space needed by the number, even above 9999.
	var amount := str(gold)
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var coin_x := WIDTH - 23 - width
	var hero := _name
	if font.get_string_size(hero, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > coin_x - 46:
		while hero.length() > 0 and font.get_string_size(hero + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > coin_x - 46:
			hero = hero.left(-1)
		hero += "…"
	draw_string(font, Vector2(43, 35), hero, HORIZONTAL_ALIGNMENT_LEFT, coin_x - 46, 10, Trim.TEXT)
	draw_texture_rect(Trim.art("coins"), Rect2(coin_x, 26, 12, 12), false)
	draw_string(font, Vector2(coin_x + 13, 35), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiStyle.TITLE)

func _draw_level() -> void:
	draw_circle(BADGE, 14, Trim.INK)
	draw_circle(BADGE + Vector2.DOWN, 11, Color("352740"))
	draw_circle(BADGE + Vector2.DOWN, 9.5, Color("241932"))
	draw_texture_rect(Trim.art("medallion_rim"), Rect2(2, 2, 38, 35), false)
	var font := UiStyle.DISPLAY_FONT
	var font_size := 17 if level < 10 else 14
	draw_string(font, Vector2(5, 25), str(level), HORIZONTAL_ALIGNMENT_CENTER, 32, font_size, Color("ffedb9"))

func _bar(y: int, ratio: float, label: String, kind: String, trail: float = 0.0) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var bar := Trim.art(kind + "_bar")
	# Three slices horizontally, keeping both golden finials round.
	draw_texture_rect_region(bar, Rect2(41, y, 12, 13), Rect2(0, 0, 45, 52))
	draw_texture_rect_region(bar, Rect2(53, y, 84, 13), Rect2(45, 0, 154, 52))
	draw_texture_rect_region(bar, Rect2(137, y, 12, 13), Rect2(199, 0, 45, 52))
	var track := Rect2(49, y + 3, 92, 7)
	if ratio < 1:
		draw_rect(Rect2(track.position + Vector2.RIGHT * track.size.x * ratio, Vector2(track.size.x * (1 - ratio), track.size.y)), Trim.SHADE)
	if trail > ratio:
		draw_rect(Rect2(track.position + Vector2.RIGHT * track.size.x * ratio, Vector2(track.size.x * (trail - ratio), track.size.y)), Color("e6ad65"))
	var at := Vector2(41, y + 10)
	draw_string_outline(Trim.FONT, at, label, HORIZONTAL_ALIGNMENT_CENTER, 108, 10, 2, Trim.SHADE)
	draw_string(Trim.FONT, at, label, HORIZONTAL_ALIGNMENT_CENTER, 108, 10, Color.WHITE)
	draw_texture_rect(Trim.art(kind), Rect2(35, y, 13, 13), false)
