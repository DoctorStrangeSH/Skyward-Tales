extends RefCounted

## Shared raised brass lip and ink inlay. All dimensions are HUD pixels.
const INK := Color("0d1020")
const TEXT := UiStyle.TEXT
const GOLD := UiStyle.GOLD
const TEAL := UiStyle.TEAL
const SHADE := Color("070812d6")

## Owner's HUD kit. WorldArt shares the same texture between every panel.
static func art(id: String) -> Texture2D:
	return WorldArt.texture("ui/hud/%s.png" % id)

static func _plate(item: CanvasItem, rect: Rect2, cut: float, top: Color, bottom: Color) -> void:
	var p := rect.position
	var q := rect.end
	var points := PackedVector2Array([
		p + Vector2(0, cut), p + Vector2(cut, 0), Vector2(q.x - cut, p.y), Vector2(q.x, p.y + cut),
		q - Vector2(0, cut), q - Vector2(cut, 0), Vector2(p.x + cut, q.y), Vector2(p.x, q.y - cut),
	])
	item.draw_polygon(points, PackedColorArray([top, top, top, top, bottom, bottom, bottom, bottom]))

static func frame(item: CanvasItem, rect: Rect2, cut: float = 6.0) -> void:
	# Containers get a first draw before their children are measured.
	if minf(rect.size.x, rect.size.y) <= cut * 2 + 3:
		return
	_plate(item, Rect2(rect.position + Vector2(0, 1), rect.size).grow(1), cut + 1, Color("110f1ad6"), Color("09081194"))
	_plate(item, rect, cut, Color("efcc86"), Color("926340"))
	_plate(item, rect.grow(-1), cut - 0.5, Color("4a3128"), Color("2a1b22"))
	_plate(item, rect.grow(-2), cut - 1, Color("323852"), Color("161323"))
	_plate(item, rect.grow(-3), cut - 1.5, Color("191e35"), INK)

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
