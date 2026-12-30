extends PanelContainer
class_name ActionBar

## The bottom panel: mouse attacks (ЛКМ/ПКМ), skills 1–4 (drop targets),
## dodge, potions, the experience line and shortcuts to the book tabs.
const Trim := preload("res://scripts/hud_trim.gd")

signal skill_dropped(slot_index: int, skill_id: String)
## Use the same input routes as keyboard controls, including Tab recall.
signal menu_requested(keycode: int)
signal skills_requested

const HOTKEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_SPACE, KEY_Q, KEY_R]
const SHORTCUTS := ["hero", "journal", "map", "talents", "craft", "bestiary"]

var _padding := StyleBoxEmpty.new()
var _column := VBoxContainer.new()
var mouse_slots: Array = []
## The seven slots main fills: skills 1–4, dodge, Q, R.
var slots: Array = []
var xp_bar: ProgressBar
var xp_label: Label
var menu_buttons: Dictionary = {}
var shortcut_buttons: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_padding.set_content_margin_all(10)
	add_theme_stylebox_override("panel", _padding)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 9)
	_column.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)
	for index in 2:
		var slot := HotbarSlot.new()
		row.add_child(slot)
		mouse_slots.append(slot)
	_divider(row)
	for index in HOTKEYS.size():
		if index == 4 or index == 5:
			_divider(row)
		var slot := HotbarSlot.new()
		if index < 4:
			slot.skill_index = index
			slot.skill_dropped.connect(func(i: int, id: String) -> void: skill_dropped.emit(i, id))
		# Route the click through the normal key handler for the same cost,
		# cooldown and restrictions (dialogue, crafting, pausing).
		var hotkey: int = HOTKEYS[index]
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not get_tree().paused:
				slot.accept_event()
				if slot.empty_skill:
					skills_requested.emit()
				else:
					menu_requested.emit(hotkey))
		row.add_child(slot)
		slots.append(slot)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 0)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)
	for id in SHORTCUTS:
		for tab in MenuTabs.TABS:
			if tab[0] != id:
				continue
			var key := str(tab[2])
			var button := _button(id, "%s — %s" % [tab[1], key], key.unicode_at(0))
			grid.add_child(button)
			shortcut_buttons[id] = button
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 15)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(xp_row)
	# The entire experience gauge recalls the last open tab, like Tab.
	var menu := _button("", "Меню игры  [Tab]  ·  Последняя открытая вкладка", KEY_TAB)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_row.add_child(menu)
	menu_buttons["hero"] = menu
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.max_value = 1.0
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := UiStyle.inset(Color("1d131a"), Color("926e50"), 0)
	var fill := UiStyle.inset(Color("d28c36"), Color("ffe596"), 0)
	fill.set_border_width_all(0)
	fill.border_width_top = 1
	xp_bar.add_theme_stylebox_override("background", back)
	xp_bar.add_theme_stylebox_override("fill", fill)
	menu.add_child(xp_bar)
	xp_bar.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	xp_bar.offset_top = -3
	xp_bar.offset_bottom = 3
	xp_bar.offset_left = 8
	xp_bar.offset_right = 0
	menu.mouse_entered.connect(func() -> void: back.border_color = UiStyle.TITLE)
	menu.mouse_exited.connect(func() -> void: back.border_color = Color("926e50"))
	xp_label = UiStyle.label("", 9, UiStyle.TITLE)
	xp_label.add_theme_font_override("font", ThemeDB.fallback_font)
	xp_label.add_theme_constant_override("outline_size", 2)
	xp_label.add_theme_color_override("font_outline_color", Trim.INK)
	xp_label.custom_minimum_size.x = 53
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.mouse_filter = Control.MOUSE_FILTER_STOP
	xp_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xp_label.tooltip_text = "Таланты и черты героя  [T]"
	xp_label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			xp_label.accept_event()
			menu_requested.emit(KEY_T))
	xp_row.add_child(xp_label)

	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var tall := get_viewport_rect().size.y >= 420
	_padding.content_margin_top = 7 if tall else 4
	_padding.content_margin_bottom = 6 if tall else 3
	_column.add_theme_constant_override("separation", 1 if tall else 0)
	reset_size()

func _button(id: String, caption: String, key: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.accessibility_name = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = caption
	if not id.is_empty():
		button.custom_minimum_size = Vector2(16, 14)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var art := WorldArt.texture("ui/menu_%s.png" % id)
		button.draw.connect(func() -> void:
			button.draw_texture_rect(art, Rect2(1, 0, 14, 14), false))
	for state in ["normal", "hover", "pressed", "focus"]:
		var box: StyleBox = StyleBoxEmpty.new()
		if not id.is_empty() and state in ["hover", "pressed"]:
			box = UiStyle.inset(Color("714733"), Color("d49953"), 0)
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(func() -> void: menu_requested.emit(key))
	return button

func _draw() -> void:
	Trim.frame(self, Rect2(Vector2.ZERO, size))
	var flourish := UiStyle.Gilded.texture("flourish")
	var y := (size.y - 20) * 0.5
	draw_texture_rect(flourish, Rect2(-3.5, y, 7, 20), false)
	draw_texture_rect(flourish, Rect2(size.x - 3.5, y, -7, 20), false)

func _divider(row: HBoxContainer) -> void:
	var space := Control.new()
	space.custom_minimum_size.x = 1
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(space)

func set_experience(level: int, current: int, needed: int, unspent: int = 0, traits: int = 0) -> void:
	xp_bar.value = clampf(float(current) / maxf(1.0, float(needed)), 0.0, 1.0)
	var text := "ур. %d · %d/%d" % [level, current, needed]
	if unspent > 0:
		text += "  ·  очков %d" % unspent
	if traits > 0:
		text += "  ·  Выбор черты" if traits == 1 else "  ·  Новые черты ×%d" % traits
	xp_label.text = text + ("  [T]" if unspent + traits > 0 else "")
	xp_label.add_theme_color_override("font_color", Trim.GOLD if unspent + traits > 0 else UiStyle.TITLE)

func _process(_delta: float) -> void:
	var view := get_viewport_rect().size
	position = Vector2(round((view.x - size.x) * 0.5), view.y - size.y - (9 if view.y >= 420 else 5))
