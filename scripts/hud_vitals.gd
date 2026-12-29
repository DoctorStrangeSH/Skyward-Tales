extends Control
class_name HudVitals

## Portrait, level, purse and vitals. XP and unspent points live on ActionBar.
const Trim := preload("res://scripts/hud_trim.gd")
const FaceAtlas := preload("res://scripts/face_atlas.gd")
const BADGE := Vector2(23, 25)
const PORTRAIT_RADIUS := 19.0
const WIDTH := 174
const HEIGHT := 53
const HP := Color("ce414d")
const MP := Color("428fdb")

var level: int = 1
var health: int = 100
var max_health: int = 100
var mana: int = 60
var max_mana: int = 60
var gold: int = 0
var _name := ""
var _portrait: AtlasTexture
var _gender := ""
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
	if _gender != player.hero_gender:
		_gender = player.hero_gender
		_portrait = FaceAtlas.get_face("hero_" + _gender) as AtlasTexture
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
	var font := UiFont.font()
	Trim.frame(self, Rect2(11, 2, WIDTH - 11, 49))
	_draw_portrait()
	# The purse takes only the space needed by the number, even above 9999.
	var amount := str(gold)
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.BASE).x
	var coin_x := WIDTH - 22 - width
	var hero := _name
	if font.get_string_size(hero, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.BASE).x > coin_x - 50:
		while hero.length() > 0 and font.get_string_size(hero + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.BASE).x > coin_x - 50:
			hero = hero.left(-1)
		hero += "…"
	draw_string(font, Vector2(47, 15), hero, HORIZONTAL_ALIGNMENT_LEFT, coin_x - 50, UiFont.BASE, Trim.TEXT)
	draw_texture_rect(Trim.art("coins"), Rect2(coin_x, 5, 13, 13), false)
	draw_string(font, Vector2(coin_x + 14, 15), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.BASE, Trim.GOLD)
	_bar(20, float(health) / max_health, HP, "%d/%d" % [health, max_health], "health", _trail)
	_bar(34, float(mana) / max_mana, MP, "%d/%d" % [mana, max_mana], "mana")

func _draw_portrait() -> void:
	draw_circle(BADGE + Vector2.DOWN, 23.0, Trim.SHADE)
	draw_circle(BADGE, 21.0, Trim.INK)
	if _portrait != null:
		# Use the same portrait as the picker, clipped to the level medallion.
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 32:
			var dir := Vector2.from_angle(i * TAU / 32.0)
			points.append(BADGE + dir * PORTRAIT_RADIUS)
			uv.append((_portrait.region.get_center() + dir * _portrait.region.size * 0.5) / _portrait.atlas.get_size())
		draw_polygon(points, PackedColorArray([Color.WHITE]), uv, _portrait.atlas)
	draw_texture_rect(Trim.art("level_badge_rim"), Rect2(0, 2, 46, 46), false, Color("eed9c9"))
	Trim.frame(self, Rect2(11, 39, 24, 14), 5)
	draw_string(UiFont.font(), Vector2(11, 49), str(level), HORIZONTAL_ALIGNMENT_CENTER, 24, UiFont.BASE, Trim.TEXT)

func _bar(y: int, ratio: float, color: Color, label: String, kind: String, trail: float = 0.0) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var rect := Rect2(60, y, 104, 10)
	draw_texture_rect(Trim.art(kind), Rect2(45, y - 2, 14, 14), false)
	draw_rect(rect.grow(1), Color("736053"))
	draw_rect(rect, Color("070717"))
	if trail > ratio:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * trail, rect.size.y)), Color("e6ad65"))
	if ratio > 0.0:
		var fill := Trim.art(kind + "_fill")
		var inner := Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y))
		draw_rect(inner, color)
		draw_texture_rect_region(fill, inner, Rect2(0, 0, fill.get_width() * ratio, fill.get_height()), Color(1, 1, 1, 0.7))
	var at := rect.position + Vector2(0, 8)
	draw_string_outline(UiFont.font(), at, label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, UiFont.BASE, 2, Trim.SHADE)
	draw_string(UiFont.font(), at, label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, UiFont.BASE, Color.WHITE)
