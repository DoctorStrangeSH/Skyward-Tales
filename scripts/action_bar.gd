extends PanelContainer
class_name ActionBar

## The bottom panel: mouse attacks (ЛКМ/ПКМ), skills 1–4 (drop targets),
## dodge, potions, the experience line and a button for every window.
const Trim := preload("res://scripts/hud_trim.gd")

signal skill_dropped(slot_index: int, skill_id: String)
## Asks main to act as if this key was pressed (C, J, M, T, B, K).
signal menu_requested(keycode: int)

## One button for the one tabbed window (owner's list №28).
const MENU := [
	["hero", KEY_TAB, "Меню игры — Tab\nГерой I · Журнал J · Карта M · Таланты T · Бестиарий K · Занятия L · Ремесло B"],
]

var mouse_slots: Array = []
## The seven slots main fills: skills 1–4, dodge, Q, R.
var slots: Array = []
var xp_bar: ProgressBar
var xp_label: Label
var menu_buttons: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var padding := StyleBoxEmpty.new()
	padding.set_content_margin_all(4)
	padding.content_margin_left = 9
	padding.content_margin_right = 9
	add_theme_stylebox_override("panel", padding)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	for index in 2:
		var slot := HotbarSlot.new()
		row.add_child(slot)
		mouse_slots.append(slot)
	_divider(row)
	for index in 7:
		if index == 4 or index == 5:
			_divider(row)
		var slot := HotbarSlot.new()
		if index < 4:
			slot.skill_index = index
			slot.skill_dropped.connect(func(i: int, id: String) -> void: skill_dropped.emit(i, id))
		row.add_child(slot)
		slots.append(slot)
	_divider(row)
	var menu := GridContainer.new()
	menu.columns = 1
	menu.add_theme_constant_override("h_separation", 1)
	menu.add_theme_constant_override("v_separation", 0)
	row.add_child(menu)
	for entry in MENU:
		var button := Button.new()
		button.custom_minimum_size = HotbarSlot.SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.accessibility_name = "Меню игры — Tab"
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = str(entry[2])
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		button.draw.connect(func() -> void:
			button.draw_texture_rect(Trim.art("bag"), Rect2(0, 0, 26, 26), false)
			button.draw_string(UiFont.font(), Vector2(0, 35), "Tab", HORIZONTAL_ALIGNMENT_CENTER, 26, UiFont.BASE, Trim.GOLD))
		for state in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = {"normal": Color.TRANSPARENT, "hover": Color("36535d"), "pressed": Color("24414b")}[state]
			box.set_corner_radius_all(2)
			box.set_content_margin_all(0)
			button.add_theme_stylebox_override(state, box)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var keycode: int = entry[1]
		button.pressed.connect(func() -> void: menu_requested.emit(keycode))
		menu.add_child(button)
		menu_buttons[str(entry[0])] = button
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 4)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(xp_row)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(0, 3)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bar.max_value = 1.0
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color("373851")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Trim.TEAL
	fill.border_color = Color("ccfff0")
	fill.border_width_top = 1
	xp_bar.add_theme_stylebox_override("background", back)
	xp_bar.add_theme_stylebox_override("fill", fill)
	xp_row.add_child(xp_bar)
	xp_label = UiStyle.label("", 9, Trim.TEAL)
	xp_row.add_child(xp_label)

func _draw() -> void:
	Trim.frame(self, Rect2(Vector2.ZERO, size))
	for edge in [2, size.x - 2]:
		Trim.jewel(self, Vector2(edge, floorf(size.y / 2.0)), 4.0)

func _divider(row: HBoxContainer) -> void:
	var line := ColorRect.new()
	line.color = Color("806548")
	line.custom_minimum_size = Vector2(1, 20)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 1)
	pad.add_theme_constant_override("margin_right", 1)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(line)
	row.add_child(pad)

func set_experience(_level: int, current: int, needed: int, unspent: int = 0) -> void:
	xp_bar.value = clampf(float(current) / maxf(1.0, float(needed)), 0.0, 1.0)
	# Unspent skill points stay in sight (the first-hour bot that never opened
	# the tree died twenty times at the Guardian; a player could too).
	xp_label.text = "Опыт %d/%d%s" % [current, needed, ("  · очков: %d (T)" % unspent) if unspent > 0 else ""]
	xp_label.add_theme_color_override("font_color", Trim.GOLD if unspent > 0 else Trim.TEAL)
	xp_bar.tooltip_text = "Опыт до следующего уровня"

## Keep the bar centred at the bottom whatever its width.
func _process(_delta: float) -> void:
	var view := get_viewport_rect().size
	position = Vector2(round((view.x - size.x) * 0.5), view.y - size.y - 5)
