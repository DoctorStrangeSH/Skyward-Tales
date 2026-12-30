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

## Use the same embossed corners for large journal pages and the HUD.
static func frame(item: CanvasItem, rect: Rect2) -> void:
	item.draw_style_box(UiStyle.panel(), rect)

## Foreground ornament on top of a portrait. Leave input to the image
## or any preview switch at its lower edge.
static func mount(picture: Control) -> void:
	var rim := Panel.new()
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rim.add_theme_stylebox_override("panel", UiStyle.relief("border", 0))
	picture.add_child(rim)
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func crest(item: CanvasItem, at: Vector2, width: float = 42.0) -> void:
	var size := Vector2(width, width / 3.0)
	item.draw_texture_rect(UiStyle.Gilded.texture("crest"), Rect2(at - size * 0.5, size), false)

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

## Three slices keep the enamel end caps round at any length. The dark
## overlay removes only the missing resource; the amber gap follows hits.
static func meter(item: CanvasItem, rect: Rect2, ratio: float, kind: String, trail := 0.0) -> void:
	var tube := art(kind + "_bar")
	var at := rect.position - Vector2(4, 3.5)
	var width := rect.size.x
	var height := rect.size.y + 7.0
	item.draw_texture_rect_region(tube, Rect2(at, Vector2(10, height)), Rect2(0, 0, 38, 52))
	item.draw_texture_rect_region(tube, Rect2(at.x + 10, at.y, width - 12, height), Rect2(38, 0, 168, 52))
	item.draw_texture_rect_region(tube, Rect2(at.x + width - 2, at.y, 10, height), Rect2(206, 0, 38, 52))
	# Keep the precious metal ends outside the liquid mask.
	var inside := rect.grow_individual(-2.2, 0, -2.2, 0)
	var start := clampf(ratio, 0.0, 1.0) * inside.size.x
	if start < inside.size.x:
		var rest := Rect2(inside.position.x + start, inside.position.y, inside.size.x - start, inside.size.y)
		item.draw_rect(rest, Color("180f27f5"))
		item.draw_line(rest.position, rest.position + Vector2(rest.size.x, 0), Color("502736"), 1.0)
	if trail > ratio:
		item.draw_rect(Rect2(inside.position.x + start, inside.position.y, inside.size.x * trail - start, inside.size.y), Color("ffc374"))
	if ratio > 0 and ratio < 1:
		var tip := inside.position + Vector2(start, 0)
		item.draw_line(tip, tip + Vector2(0, inside.size.y), Color("fff7d9bb"), 0.8)
