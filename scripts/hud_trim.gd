extends RefCounted

## Shared gilded frames. All dimensions are HUD pixels.
const FONT := preload("res://assets/fonts/Alegreya-Medium.ttf")
const INK := Color("071126")
const TEXT := UiStyle.TEXT
const GOLD := UiStyle.GOLD
const TEAL := UiStyle.TEAL
const SHADE := Color("060d20d9")

## Owner's HUD kit. WorldArt shares the same texture between every panel.
static func art(id: String) -> Texture2D:
	return WorldArt.texture("ui/hud/%s.png" % id)

## Remove excess vertical font metrics from tightly stacked HUD lines.
static var _compact: FontVariation

static func label(text: String, size: int, color: Color) -> Label:
	if _compact == null:
		_compact = FontVariation.new()
		_compact.base_font = FONT
		_compact.spacing_top = -2
		_compact.spacing_bottom = -2
	var result := UiStyle.label(text, size, color)
	result.add_theme_font_override("font", _compact)
	result.add_theme_font_size_override("font_size", size)
	return result

## Chamfered metal edge, with the largest contrast on the lit top bevel.
static func frame(item: CanvasItem, rect: Rect2) -> void:
	if minf(rect.size.x, rect.size.y) <= 12:
		return
	var a := rect.position + Vector2.ONE
	var b := rect.end - Vector2.ONE
	var rim := PackedVector2Array([
		a + Vector2(4, 0), Vector2(b.x - 4, a.y), Vector2(b.x, a.y + 4), b - Vector2(0, 4),
		b - Vector2(4, 0), Vector2(a.x + 4, b.y), Vector2(a.x, b.y - 4), a + Vector2(0, 4), a + Vector2(4, 0)])
	var top := Color("18335a")
	var bottom := Color("070e21")
	item.draw_polygon(rim.slice(0, 8), PackedColorArray([top, top, top, bottom, bottom, bottom, bottom, top]))
	item.draw_polyline(rim, INK, 3.0, true)
	var shadow := Color("956039")
	var light := Color("ffe8a6")
	item.draw_polyline_colors(rim, PackedColorArray([light, GOLD, light, shadow, GOLD, shadow, GOLD, GOLD, light]), 1.0, true)
	for x in [a.x, b.x]:
		jewel(item, Vector2(x, rect.get_center().y), 2.5)

static func jewel(item: CanvasItem, at: Vector2, radius: float = 3.0) -> void:
	var a := at - Vector2(0, radius)
	var b := at + Vector2(radius, 0)
	var c := at + Vector2(0, radius)
	var d := at - Vector2(radius, 0)
	item.draw_colored_polygon(PackedVector2Array([a, b, c, d]), Color("624026"))
	item.draw_polyline(PackedVector2Array([a, b, c, d, a]), GOLD, 0.8)
	item.draw_colored_polygon(PackedVector2Array([a + Vector2.DOWN, b + Vector2.LEFT, c + Vector2.UP, d + Vector2.RIGHT]), TEAL)
	item.draw_colored_polygon(PackedVector2Array([at, b + Vector2.LEFT, c + Vector2.UP]), Color("187681"))

## Feather the chapter announcement into the world on both sides.
static func banner(item: Control) -> void:
	var rect := Rect2(Vector2.ZERO, item.size)
	item.draw_rect(rect, SHADE)
	for direction in [-1, 1]:
		var edge := rect.size.x if direction > 0 else 0.0
		var end := edge + 26 * int(direction)
		var points := PackedVector2Array([Vector2(edge, 0), Vector2(end, 0), Vector2(end, rect.size.y), Vector2(edge, rect.size.y)])
		var clear := Color(SHADE, 0)
		item.draw_polygon(points, PackedColorArray([SHADE, clear, clear, SHADE]))
	for y in [0.0, rect.size.y]:
		var center := Vector2(rect.size.x * 0.5, y)
		var offset := Vector2.RIGHT * (rect.size.x * 0.5 + 16)
		item.draw_polyline_colors(PackedVector2Array([center - offset, center, center + offset]), PackedColorArray([Color(GOLD, 0), GOLD, Color(GOLD, 0)]), 1.0)
		jewel(item, center, 3.5)
