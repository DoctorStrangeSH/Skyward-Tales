extends RefCounted

## Shared gilded frames. All dimensions are HUD pixels.
const FONT := preload("res://assets/fonts/Alegreya-Medium.ttf")
const INK := Color("1a0e17")
const TEXT := UiStyle.TEXT
const GOLD := UiStyle.GOLD
const TEAL := UiStyle.TEAL
const SHADE := Color("170d15d9")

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
	item.draw_colored_polygon(PackedVector2Array([at, b + Vector2.LEFT, c + Vector2.UP]), Color("986137"))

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

## A narrow, outlined sans stays readable on the glossy resource strips.
## Leave the book and its longer paragraphs in Alegreya.
static func counter(item: CanvasItem, at: Vector2, width: float, caption: String, height: int = 9,
		color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var type := ThemeDB.fallback_font
	item.draw_string_outline(type, at, caption, align, width, height, 2, INK)
	item.draw_string(type, at, caption, align, width, height, color)

## The two painted strips contain a top highlight and a dark lower lip.
## Scale only the fill, keeping the narrow inset and amber trail in place.
static func meter(item: CanvasItem, rect: Rect2, ratio: float, kind: String, trail := 0.0) -> void:
	item.draw_rect(rect.grow(0.9), Color("100912"))
	item.draw_rect(rect, Color("3c2330"))
	item.draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("160d19"), 1.0)
	item.draw_line(rect.end + Vector2(0, 1), rect.end + Vector2(-rect.size.x, 1), Color("815549"), 0.55)
	var width := rect.size.x
	if trail > ratio:
		item.draw_rect(Rect2(rect.position, Vector2(width * minf(trail, 1), rect.size.y)), Color("ffc374"))
	if ratio <= 0.0:
		return
	rect.size.x = minf(1, ratio) * width
	item.draw_texture_rect(art(kind + "_fill"), rect, false)
	item.draw_rect(Rect2(rect.position + Vector2(0, 1), Vector2(rect.size.x, 2)), Color("ffffff3c"))
	if ratio < 1:
		item.draw_line(rect.end - Vector2(0, rect.size.y), rect.end, Color("fff7d9bb"), 0.8)
