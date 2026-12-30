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
const SHORTCUTS := {
	"hero": "equipment", "journal": "quests", "map": "map",
	"talents": "experience", "craft": "anvil", "bestiary": "bestiary",
}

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
	var padding := StyleBoxEmpty.new()
	padding.set_content_margin_all(4)
	padding.content_margin_top = 5
	padding.content_margin_left = 9
	padding.content_margin_right = 9
	add_theme_stylebox_override("panel", padding)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 3)
	add_child(content)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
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
	_divider(row)
	var menu := _button("inventory", HotbarSlot.SIZE, "Меню игры — Tab", KEY_TAB)
	menu.tooltip_text += "\nПоследняя открытая вкладка"
	row.add_child(menu)
	menu_buttons["hero"] = menu
	_divider(content)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(grid)
	for id in SHORTCUTS:
		for tab in MenuTabs.TABS:
			if tab[0] != id:
				continue
			var key := str(tab[2])
			var button := _button(SHORTCUTS[id], Vector2(17, 17), "%s — %s" % [tab[1], key], key.unicode_at(0))
			grid.add_child(button)
			shortcut_buttons[id] = button
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 4)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(xp_row)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(0, 4)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bar.max_value = 1.0
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color("211327")
	back.border_width_bottom = 1
	back.border_color = Color("795449")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("2bb6bd")
	fill.border_color = Color("ccfff0")
	fill.border_width_top = 1
	xp_bar.add_theme_stylebox_override("background", back)
	xp_bar.add_theme_stylebox_override("fill", fill)
	xp_bar.draw.connect(func() -> void:
		for i in range(1, 10):
			xp_bar.draw_rect(Rect2(round(xp_bar.size.x * i / 10.0), 0, 1, 4), Color("0d1a3294")))
	xp_row.add_child(xp_bar)
	xp_label = Trim.label("", 9, Trim.TEAL)
	xp_label.mouse_filter = Control.MOUSE_FILTER_STOP
	xp_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xp_label.tooltip_text = "Таланты и черты героя  [T]"
	xp_label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			xp_label.accept_event()
			menu_requested.emit(KEY_T))
	xp_row.add_child(xp_label)

func _button(art_id: String, extent: Vector2, caption: String, key: int) -> Button:
	var button := Button.new()
	button.custom_minimum_size = extent
	button.focus_mode = Control.FOCUS_NONE
	button.accessibility_name = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = caption
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.draw.connect(func() -> void:
		var picture := Rect2(Vector2.ZERO, extent)
		var large := key == KEY_TAB
		if large:
			picture = Rect2(3, 1, 18, 18)
		button.draw_texture_rect(Trim.art(art_id), picture, false)
		if large:
			HotbarSlot.draw_key(button, "Tab", Trim.GOLD))
	for state in ["normal", "hover", "pressed"]:
		var box := UiStyle.relief("button" if state == "normal" else "selected", 0)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(func() -> void: menu_requested.emit(key))
	return button

func _draw() -> void:
	Trim.frame(self, Rect2(Vector2.ZERO, size))
	Trim.crest(self, Vector2(size.x * 0.5, 1.1), 35)
	for x in [2, size.x - 2]:
		Trim.jewel(self, Vector2(x, size.y * 0.5), 3.2)

func _divider(row: HBoxContainer) -> void:
	var line := ColorRect.new()
	line.color = Color("97745e")
	line.custom_minimum_size = Vector2(1, 20)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 1)
	pad.add_theme_constant_override("margin_right", 1)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(line)
	row.add_child(pad)

func set_experience(_level: int, current: int, needed: int, unspent: int = 0, traits: int = 0) -> void:
	xp_bar.value = clampf(float(current) / maxf(1.0, float(needed)), 0.0, 1.0)
	# Unspent skill points stay in sight (the first-hour bot that never opened
	# the tree died twenty times at the Guardian; a player could too).
	var text := "Опыт %d/%d" % [current, needed]
	if unspent > 0:
		text += "  ·  очков %d" % unspent
	if traits > 0:
		text += "  ·  Выбор черты" if traits == 1 else "  ·  Новые черты ×%d" % traits
	xp_label.text = text + ("  [T]" if unspent + traits > 0 else "")
	xp_label.add_theme_color_override("font_color", Trim.GOLD if unspent + traits > 0 else Trim.TEAL)
	xp_bar.tooltip_text = "Опыт до следующего уровня"

## Keep the bar centred at the bottom whatever its width.
func _process(_delta: float) -> void:
	var view := get_viewport_rect().size
	position = Vector2(round((view.x - size.x) * 0.5), view.y - size.y - 5)
