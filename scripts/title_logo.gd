extends Control

## Hand-set two-line wordmark with a winged sky seal.
const FONT := preload("res://assets/fonts/Cinzel-Bold.ttf")
const INK := Color("0a1028")
const BRASS := Color("ad6633")
const GOLD := Color("ffd78e")
const LIGHT := Color("fff3c9")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(280, 129)

func _draw() -> void:
	var cx := size.x * 0.5
	var seal := Vector2(cx, 17)
	for side in [-1, 1]:
		var dir := Vector2(side, 1)
		for index in 3:
			var root := seal + dir * Vector2(8 - index, -2 + index * 3)
			var span := 22.0 - 5.0 * index
			draw_colored_polygon(PackedVector2Array([
				root, root + dir * Vector2(span + 4, -4), root + dir * Vector2(span - 2, -1.5),
				root + dir * Vector2(7, 1.3), root + dir * Vector2(1, 1.9)
			]), LIGHT.lerp(Color("eeac60"), index * 0.37))
		draw_line(seal + dir * Vector2(27, 1), seal + dir * Vector2(70, 1), Color("e6bb77ac"), 0.45, true)
		_diamond(seal + dir * Vector2(41, 1), Vector2(2.5, 1.4), GOLD)
		_diamond(seal + dir * Vector2(74, 1), Vector2(1.7, 1.7), GOLD)
		var at := Vector2(cx, 88)
		draw_line(at + dir * Vector2(65, 0), at + dir * Vector2(106, 0), GOLD, 0.6, true)
		_diamond(at + dir * Vector2(70, 0), Vector2(4, 2), GOLD)
		_diamond(at + dir * Vector2(108, 0), Vector2(2, 1.5), GOLD)
	_diamond(seal, Vector2(8, 15), GOLD)
	_diamond(seal, Vector2(6.7, 12.5), INK)
	_diamond(seal, Vector2(4.5, 9.5), Color("47c5bf"))
	_diamond(seal, Vector2(2.2, 7), Color("c3fff4"))
	_diamond(seal, Vector2(13, 1.25), LIGHT)
	_word("SKYWARD", 41, 65)
	_word("TALES", 34, 100)
	var caption := "Угасающее небо"
	var f := UiStyle.DISPLAY_FONT
	var start := Vector2(cx - f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, 120)
	draw_string_outline(f, start, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 3, INK)
	draw_string(f, start, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("c0f0ee"))

func _diamond(center: Vector2, extent: Vector2, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center - Vector2.RIGHT * extent, center - Vector2.DOWN * extent,
		center + Vector2.RIGHT * extent, center + Vector2.DOWN * extent]), tint)

func _word(word: String, px: int, baseline: float) -> void:
	var start := Vector2((size.x - FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5, baseline)
	draw_string_outline(FONT, start + Vector2(0, 2), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, INK)
	draw_string_outline(FONT, start, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 2, Color("371b29"))
	draw_string(FONT, start + Vector2(0, 1.8), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, BRASS)
	draw_string(FONT, start + Vector2(0, 0.75), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD)
	draw_string(FONT, start, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, LIGHT)
