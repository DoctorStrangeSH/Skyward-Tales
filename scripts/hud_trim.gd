extends RefCounted

## Shared gilded frames. All dimensions are HUD pixels.
const FONT := preload("res://assets/fonts/Alegreya-Medium.ttf")
const INK := Color("0d1020")
const TEXT := UiStyle.TEXT
const GOLD := UiStyle.GOLD
const TEAL := UiStyle.TEAL
const SHADE := Color("070812d6")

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

## Preserve the curls of the square inventory frame on a wide HUD panel.
## Sample the straight edge beside the sapphire to avoid stretching the gem.
static func frame(item: CanvasItem, rect: Rect2) -> void:
	const CORNER := 10.0
	if minf(rect.size.x, rect.size.y) <= CORNER * 2:
		return
	var edge := art("inventory_slot")
	var a := rect.position
	var b := rect.end - Vector2.ONE * CORNER
	var span := b - a - Vector2.ONE * CORNER
	item.draw_rect(Rect2(a + Vector2(2, 3), rect.size - Vector2(4, 3)), SHADE)
	item.draw_texture_rect_region(edge, Rect2(a + Vector2.ONE * CORNER, span), Rect2(30, 30, 40, 40))
	item.draw_texture_rect_region(edge, Rect2(a.x, a.y, CORNER, CORNER), Rect2(0, 8, 32, 32))
	item.draw_texture_rect_region(edge, Rect2(b.x, a.y, CORNER, CORNER), Rect2(67, 8, 32, 32))
	item.draw_texture_rect_region(edge, Rect2(a.x, b.y, CORNER, CORNER), Rect2(0, 68, 32, 32))
	item.draw_texture_rect_region(edge, Rect2(b.x, b.y, CORNER, CORNER), Rect2(67, 68, 32, 32))
	item.draw_texture_rect_region(edge, Rect2(a.x + CORNER, a.y, span.x, CORNER), Rect2(25, 8, 4, 32))
	item.draw_texture_rect_region(edge, Rect2(a.x + CORNER, b.y, span.x, CORNER), Rect2(40, 68, 20, 32))
	item.draw_texture_rect_region(edge, Rect2(a.x, a.y + CORNER, CORNER, span.y), Rect2(0, 40, 32, 20))
	item.draw_texture_rect_region(edge, Rect2(b.x, a.y + CORNER, CORNER, span.y), Rect2(67, 40, 32, 20))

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
