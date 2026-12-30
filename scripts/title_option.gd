extends Button

## A real button retains navigation, tooltips and accessibility. Draw the
## ribbon and lettering together so the brass trim can follow keyboard focus.
const TRIM := preload("res://scripts/hud_trim.gd")

func _init() -> void:
	custom_minimum_size = Vector2(172, 27)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus())

func _draw() -> void:
	var active := has_focus()
	var pressed_down := is_pressed()
	var mid := size.y * 0.5
	var rect := Rect2(Vector2(0, 1 if pressed_down else 0), size)
	_ribbon(rect.grow(0.9), Color("200e12d0"), Color("190d17e5"))
	if active:
		_ribbon(rect, Color("fff5be"), Color("dd9c47"))
		_ribbon(rect.grow(-1), Color("905535"), Color("7d4626"))
		_ribbon(rect.grow(-1.6), Color("ffe6a1"), Color("e4a957") if not pressed_down else Color("c78d4f"))
	else:
		_ribbon(rect, Color("e5c181e8"), Color("98673dec"))
		_ribbon(rect.grow(-0.9), Color("43282bf4"), Color("21161ef2"))
	for x in [9.5, size.x - 9.5]:
		var at := Vector2(x, rect.position.y + mid)
		if active:
			TRIM.jewel(self, at, 3.8)
		else:
			draw_colored_polygon(PackedVector2Array([at + Vector2.UP * 2.3, at + Vector2.RIGHT * 1.6,
				at + Vector2.DOWN * 2.3, at + Vector2.LEFT * 1.6]), Color("c09962"))
	var font := UiStyle.DISPLAY_FONT
	var px := 13 if text.length() > 17 else 15
	var baseline := rect.position.y + mid + (font.get_ascent(px) - font.get_descent(px)) * 0.5
	draw_string(font, Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px,
		Color("362032") if active else Color("fff0d3"))

func _ribbon(rect: Rect2, top: Color, bottom: Color) -> void:
	var a := rect.position
	var b := rect.end
	var m := rect.get_center().y
	var c := rect.size.y * 0.30
	draw_polygon(PackedVector2Array([
		a + Vector2(c, 0), Vector2(b.x - c, a.y), Vector2(b.x, m), b - Vector2(c, 0),
		Vector2(a.x + c, b.y), Vector2(a.x, m)
	]), PackedColorArray([top, top, top.lerp(bottom, 0.5), bottom, bottom, top.lerp(bottom, 0.5)]))
