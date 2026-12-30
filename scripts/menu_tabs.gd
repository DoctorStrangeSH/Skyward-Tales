extends HBoxContainer
class_name MenuTabs

## Owner's list №28: one game window with tabs instead of many buttons.
## The strip sits on top of whichever window is open (hero, journal, map,
## talents, bestiary, activities, calendar, crafting) — every one of them takes the
## same frame under it, so switching tabs feels like one book.

signal tab_requested(tab_id: String)

const Trim := preload("res://scripts/hud_trim.gd")
const TABS := [
	["hero", "Герой", "I"], ["journal", "Журнал", "J"], ["map", "Карта", "M"], ["talents", "Таланты", "T"],
	["bestiary", "Бестиарий", "K"], ["activities", "Занятия", "L"], ["calendar", "Календарь", "N"], ["craft", "Ремесло", "B"],
]
## The common frame of every tabbed window.
const FRAME := Rect2(12, 21, 616, 335)
const ART := preload("res://assets/ui/skyward_dusk.png")

var buttons: Dictionary = {}

func _ready() -> void:
	position = Vector2(FRAME.position.x, 2)
	size = Vector2(FRAME.size.x, 19)
	add_theme_constant_override("separation", 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in TABS:
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(64, 19)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_constant_override("h_separation", 2)
		button.add_theme_font_override("font", Trim.FONT)
		button.add_theme_font_size_override("font_size", 11)
		button.tooltip_text = "%s — клавиша %s" % [entry[1], entry[2]]
		UiStyle.small_toggle(button)
		var tab_id: String = entry[0]
		var path := str({"activities": "icons/fair_wreath.png", "calendar": "icons/song_scroll.png"}.get(tab_id, "ui/menu_%s.png" % tab_id))
		button.icon = WorldArt.texture(path)
		button.add_theme_constant_override("icon_max_width", 12)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var on: bool = state.contains("pressed")
			var tint := Color("11506a") if on else (Color("193556") if state == "hover" else UiStyle.SLOT_BG)
			var box := UiStyle.inset(tint, UiStyle.GOLD if on else UiStyle.SLOT_EDGE, 1)
			box.content_margin_left = 3
			box.content_margin_right = 17
			box.border_width_bottom = 2 if on else 1
			button.add_theme_stylebox_override(state, box)
		var key := Trim.label(entry[2], 10, UiStyle.TEAL)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.add_theme_stylebox_override("normal", UiStyle.inset(Color("0b1321"), Color("36505a"), 0))
		button.add_child(key)
		key.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		key.offset_left = -14
		key.offset_right = -3
		key.offset_top = -7
		key.offset_bottom = 6
		button.pressed.connect(func() -> void:
			button.button_pressed = true
			tab_requested.emit(tab_id))
		add_child(button)
		buttons[tab_id] = button
	visible = false

func select(tab_id: String) -> void:
	visible = not tab_id.is_empty()
	for id in buttons:
		(buttons[id] as Button).set_pressed_no_signal(id == tab_id)

## A detail of the title illustration, cropped to fill its panel. The art
## remains mouse-transparent even on top of draggable items or buttons.
static func landscape(region: Rect2, height: int, tint: Color = Color.WHITE) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = ART
	atlas.region = region
	atlas.filter_clip = true
	var scene := TextureRect.new()
	scene.texture = atlas
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	scene.custom_minimum_size.y = height
	scene.self_modulate = tint
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return scene

## Puts a window into the common frame.
static func fit(window: Control) -> void:
	window.position = FRAME.position
	window.custom_minimum_size = FRAME.size
	window.size = FRAME.size
	window.clip_contents = true
